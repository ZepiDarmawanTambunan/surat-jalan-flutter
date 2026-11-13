// Tes regresi hasil audit bug & penanganan error (2026-11-13):
// 1. Impor database harus menolak cadangan versi lebih baru & DB
//    asing (dulu diterima lalu membuat aplikasi tidak bisa dibuka).
// 2. Gambar yang header-nya valid tapi isinya rusak tidak boleh
//    lolos jadi aset (dulu meledakkan semua pembuatan PDF).
// 3. Jalur bloc yang gagal harus berakhir di status gagal berpesan,
//    bukan exception diam / status menggantung.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:surat_jalan/data/datasources/pengaturan_local_datasource.dart';
import 'package:surat_jalan/data/datasources/pengguna_local_datasource.dart';
import 'package:surat_jalan/data/datasources/surat_local_datasource.dart';
import 'package:surat_jalan/data/models/aset_dokumen.dart';
import 'package:surat_jalan/data/models/pengaturan.dart';
import 'package:surat_jalan/data/models/pengguna.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/repositories/auth_repository.dart';
import 'package:surat_jalan/data/repositories/pengaturan_repository.dart';
import 'package:surat_jalan/data/repositories/surat_repository.dart';
import 'package:surat_jalan/data/services/aset_service.dart';
import 'package:surat_jalan/data/services/database_service.dart';
import 'package:surat_jalan/features/auth/bloc/auth_bloc.dart';
import 'package:surat_jalan/features/pengaturan/bloc/database_bloc.dart';

import 'helpers/test_database.dart';

/// PNG 8x8 valid (77 byte) dan versi terpotongnya (header utuh,
/// badan rusak) — pasangan untuk menguji dekode gambar.
final _pngUtuh = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAFElEQVR4nGM8ISfHgA0wYRUdtBIA0MoBFD5jqJkAAAAASUVORK5CYII=',
);
final _pngRusak = _pngUtuh.sublist(0, 40);

class _PengaturanRepoPeta extends PengaturanRepository {
  _PengaturanRepoPeta(this._nilai) : super(PengaturanLocalDatasource());

  final Map<String, String> _nilai;

  @override
  Future<Pengaturan> ambil() async => const Pengaturan();

  @override
  Future<String?> ambilNilai(String kunci) async => _nilai[kunci];

  @override
  Future<void> simpan(Pengaturan pengaturan) async {}

  @override
  Future<void> simpanNilai(String kunci, String nilai) async =>
      _nilai[kunci] = nilai;

  @override
  Future<void> hapusNilai(String kunci) async => _nilai.remove(kunci);
}

class _AuthRepoMelempar extends AuthRepository {
  _AuthRepoMelempar()
      : super(
          PenggunaLocalDatasource(),
          _PengaturanRepoPeta(const {}),
        );

  @override
  Future<Pengguna?> sesiSaatIni() =>
      Future.error(StateError('database rusak simulasi'));
}

class _DatabaseServiceMelempar extends DatabaseService {
  @override
  Future<String?> validasiImpor(String path) =>
      Future.error(const FileSystemException('hilang simulasi'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('validasi impor database (DatabaseService)', () {
    late Directory dir;
    setUpAll(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      dir = await Directory.systemTemp.createTemp('sj_audit_impor');
    });
    tearDownAll(() async {
      await dir.delete(recursive: true);
    });

    Future<String> buatDb(
      String nama, {
      required int versi,
      bool adaPengaturan = true,
    }) async {
      final path = '${dir.path}/$nama';
      final db = await openDatabase(
        path,
        version: versi < 1 ? 1 : versi,
        onCreate: (db, _) async {
          await db.execute(
              'CREATE TABLE surat (id INTEGER PRIMARY KEY, nama TEXT)');
          if (adaPengaturan) {
            await db.execute(
                'CREATE TABLE pengaturan (kunci TEXT PRIMARY KEY, nilai TEXT NOT NULL)');
          }
        },
      );
      if (versi != 1 && versi != 2 && versi != 3) {
        await db.execute('PRAGMA user_version = $versi');
      }
      await db.close();
      return path;
    }

    test('cadangan versi lebih baru (99) DITOLAK', () async {
      final path = await buatDb('baru.db', versi: 99);
      final hasil = await DatabaseService().validasiImpor(path);
      expect(hasil, isNotNull);
      expect(hasil, contains('lebih'));
    });

    test('DB asing tanpa tabel pengaturan DITOLAK', () async {
      final path = await buatDb('asing.db', versi: 0, adaPengaturan: false);
      final hasil = await DatabaseService().validasiImpor(path);
      expect(hasil, isNotNull);
    });

    test('cadangan resmi v2 dan v3 diterima', () async {
      expect(
        await DatabaseService().validasiImpor(await buatDb('v2.db', versi: 2)),
        isNull,
      );
      expect(
        await DatabaseService().validasiImpor(await buatDb('v3.db', versi: 3)),
        isNull,
      );
    });

    test('DatabaseBloc: validasi yang melempar berakhir gagal berpesan',
        () async {
      final bloc = DatabaseBloc(_DatabaseServiceMelempar());
      addTearDown(bloc.close);
      final gagal = bloc.stream
          .firstWhere((s) => s.status == DatabaseStatus.gagal);
      bloc.add(const DatabaseImporDiminta('/tidak/ada.db'));
      final state = await gagal.timeout(const Duration(seconds: 5));
      expect(state.pesan, contains('Gagal memeriksa berkas impor'));
    });
  });

  group('gambar rusak tidak boleh lolos (AsetService)', () {
    test('gambarBisaDidekode: utuh true, terpotong false', () async {
      expect(await AsetService.gambarBisaDidekode(_pngUtuh), isTrue);
      expect(await AsetService.gambarBisaDidekode(_pngRusak), isFalse);
      // Header PNG valid + badan sampah juga harus gagal dekode.
      final sampah = Uint8List.fromList(
        [..._pngUtuh.sublist(0, 8), ...List.filled(100, 0x58)],
      );
      expect(await AsetService.gambarBisaDidekode(sampah), isFalse);
    });

    test('muatAktif: unggahan rusak diganti bawaan, unggahan utuh dipakai',
        () async {
      final dir = await Directory.systemTemp.createTemp('sj_audit_aset');
      addTearDown(() => dir.delete(recursive: true));
      final pathRusak = '${dir.path}/ttd_rusak.png';
      final pathUtuh = '${dir.path}/logo_utuh.png';
      await File(pathRusak).writeAsBytes(_pngRusak);
      await File(pathUtuh).writeAsBytes(_pngUtuh);
      final repo = _PengaturanRepoPeta({
        JenisAset.ttd.kunci: pathRusak,
        JenisAset.logoPolri.kunci: pathUtuh,
      });
      final aset = await AsetService(repo).muatAktif();
      // TTD jatuh ke bawaan (bukan byte rusak).
      expect(aset.ttd, isNotNull);
      expect(aset.ttd, isNot(equals(_pngRusak)));
      // Logo memakai unggahan yang utuh.
      expect(aset.logoPolri, equals(_pngUtuh));
    });
  });

  group('penjaga repository surat', () {
    test('nama kosong ditolak', () async {
      final db = await buatDbUji();
      addTearDown(db.close);
      final repo = SuratRepository(
        SuratLocalDatasource(databaseProvider: () async => db),
      );
      expect(
        () => repo.buatSurat(const SuratDraft(
          varian: VarianSurat.sjj,
          nama: '   ',
        )),
        throwsArgumentError,
      );
    });

    test('mode manual tanpa nomor ditolak', () async {
      final db = await buatDbUji();
      addTearDown(db.close);
      final repo = SuratRepository(
        SuratLocalDatasource(databaseProvider: () async => db),
      );
      expect(
        () => repo.buatSurat(const SuratDraft(
          varian: VarianSurat.sjj,
          nama: 'BUDI',
          modeNomor: ModeNomor.manual,
          nomorManual: ' ',
        )),
        throwsArgumentError,
      );
    });
  });

  group('AuthBloc tahan database rusak', () {
    test('pemeriksaan sesi yang gagal jatuh ke login berpesan, '
        'bukan menggantung di layar pemuat', () async {
      final bloc = AuthBloc(_AuthRepoMelempar());
      addTearDown(bloc.close);
      final selesai = bloc.stream.firstWhere(
        (s) => s.status == AuthStatus.belumMasuk,
      );
      bloc.add(const AuthSesiDiperiksa());
      final state = await selesai.timeout(const Duration(seconds: 5));
      expect(state.pesan, contains('Gagal membuka data aplikasi'));
    });
  });
}
