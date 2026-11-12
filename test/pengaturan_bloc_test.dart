import 'package:flutter_test/flutter_test.dart';
import 'package:surat_jalan/data/datasources/pengaturan_local_datasource.dart';
import 'package:surat_jalan/data/datasources/pengguna_local_datasource.dart';
import 'package:surat_jalan/data/models/aset_dokumen.dart';
import 'package:surat_jalan/data/models/pengaturan.dart';
import 'package:surat_jalan/data/models/pengguna.dart';
import 'package:surat_jalan/data/repositories/auth_repository.dart';
import 'package:surat_jalan/data/repositories/pengaturan_repository.dart';
import 'package:surat_jalan/data/services/aset_service.dart';
import 'package:surat_jalan/data/services/database_service.dart';
import 'package:surat_jalan/features/pengaturan/bloc/aset_bloc.dart';
import 'package:surat_jalan/features/pengaturan/bloc/database_bloc.dart';
import 'package:surat_jalan/features/pengaturan/bloc/pengaturan_bloc.dart';

// Aturan peran revisi ke-4 diuji di LAPISAN BLOC (gerbang kedua setelah
// UI): kop & aset selain TTD khusus superadmin; penandatangan, aset
// TTD, ekspor & impor database boleh kedua peran.

const _admin = Pengguna(
  id: 2,
  username: 'admin',
  passwordHash: 'hash',
  peran: PeranPengguna.admin,
  namaTampil: 'Admin',
);

const _superadmin = Pengguna(
  id: 1,
  username: 'superadmin',
  passwordHash: 'hash',
  peran: PeranPengguna.superadmin,
  namaTampil: 'Superadmin',
);

class _AuthRepositoryPalsu extends AuthRepository {
  _AuthRepositoryPalsu(this._sesi)
      : super(PenggunaLocalDatasource(), _PengaturanRepositoryRekam());

  final Pengguna? _sesi;

  @override
  Future<Pengguna?> sesiSaatIni() async => _sesi;
}

/// PengaturanRepository yang mencatat panggilan simpan parsial.
class _PengaturanRepositoryRekam extends PengaturanRepository {
  _PengaturanRepositoryRekam() : super(PengaturanLocalDatasource());

  int panggilanSimpanKop = 0;
  int panggilanSimpanPenandatangan = 0;
  Pengaturan _tersimpan = const Pengaturan();

  @override
  Future<Pengaturan> ambil() async => _tersimpan;

  @override
  Future<void> simpanKop({
    required String namaDaerah,
    required String alamatKantor,
  }) async {
    panggilanSimpanKop++;
    _tersimpan = _tersimpan.copyWith(
      namaDaerah: namaDaerah,
      alamatKantor: alamatKantor,
    );
  }

  @override
  Future<void> simpanPenandatangan({
    required String namaPenandatangan,
    required String pangkatNrp,
    required String jabatan,
    required String anBaris,
    required String kota,
  }) async {
    panggilanSimpanPenandatangan++;
    _tersimpan = _tersimpan.copyWith(
      namaPenandatangan: namaPenandatangan,
      pangkatNrp: pangkatNrp,
      jabatan: jabatan,
      anBaris: anBaris,
      kota: kota,
    );
  }
}

/// AsetService palsu: mencatat aset yang diganti/dikembalikan.
class _AsetServicePalsu extends AsetService {
  _AsetServicePalsu() : super(_PengaturanRepositoryRekam());

  final List<JenisAset> diganti = [];
  final List<JenisAset> dikembalikan = [];

  @override
  Future<AsetDokumen> muatAktif({bool paksaMuatUlang = false}) async =>
      const AsetDokumen();

  @override
  Future<Map<JenisAset, String?>> semuaPathUnggahan() async =>
      {for (final jenis in JenisAset.values) jenis: null};

  @override
  Future<String?> simpanUnggahan(JenisAset jenis, String pathSumber) async {
    diganti.add(jenis);
    return null;
  }

  @override
  Future<void> kembalikanBawaan(JenisAset jenis) async {
    dikembalikan.add(jenis);
  }
}

/// DatabaseService palsu: validasi selalu lolos, impor dicatat.
class _DatabaseServicePalsu extends DatabaseService {
  int panggilanImpor = 0;

  @override
  Future<String?> validasiImpor(String pathBerkas) async => null;

  @override
  Future<void> imporDb(String pathBerkas) async {
    panggilanImpor++;
  }
}

void main() {
  group('PengaturanBloc — kop vs penandatangan', () {
    test('admin menyimpan KOP → ditolak, repository tidak dipanggil',
        () async {
      final repo = _PengaturanRepositoryRekam();
      final bloc = PengaturanBloc(repo, _AuthRepositoryPalsu(_admin));
      addTearDown(bloc.close);

      bloc.add(const KopDisimpan(
        namaDaerah: 'ACEH',
        alamatKantor: 'Jl. Contoh',
      ));
      final state = await bloc.stream
          .firstWhere((s) => s.status == PengaturanStatus.gagal);
      expect(state.pesanKesalahan, contains('superadmin'));
      expect(repo.panggilanSimpanKop, 0);
    });

    test('admin menyimpan PENANDATANGAN → berhasil, kop tidak berubah',
        () async {
      final repo = _PengaturanRepositoryRekam();
      final bloc = PengaturanBloc(repo, _AuthRepositoryPalsu(_admin));
      addTearDown(bloc.close);

      bloc.add(const PenandatanganDisimpan(
        namaPenandatangan: 'NAMA BARU',
        pangkatNrp: 'AKBP NRP 1',
        jabatan: 'KASUBDIT GAKKUM',
        anBaris: 'a.n. DIREKTUR',
        kota: 'Medan',
      ));
      final state = await bloc.stream
          .firstWhere((s) => s.status == PengaturanStatus.tersimpan);
      expect(repo.panggilanSimpanPenandatangan, 1);
      expect(state.pengaturan.namaPenandatangan, 'NAMA BARU');
      expect(state.pengaturan.namaDaerah, Pengaturan.defaultNamaDaerah);
    });

    test('superadmin menyimpan KOP → berhasil', () async {
      final repo = _PengaturanRepositoryRekam();
      final bloc = PengaturanBloc(repo, _AuthRepositoryPalsu(_superadmin));
      addTearDown(bloc.close);

      bloc.add(const KopDisimpan(
        namaDaerah: 'JAWA BARAT',
        alamatKantor: 'Jl. Soekarno Hatta, Bandung',
      ));
      final state = await bloc.stream
          .firstWhere((s) => s.status == PengaturanStatus.tersimpan);
      expect(repo.panggilanSimpanKop, 1);
      expect(state.pengaturan.namaDaerah, 'JAWA BARAT');
    });
  });

  group('AsetBloc — hanya TTD untuk admin', () {
    test('admin mengganti logo Polri → ditolak sebelum service dipanggil',
        () async {
      final service = _AsetServicePalsu();
      final bloc = AsetBloc(service, _AuthRepositoryPalsu(_admin));
      addTearDown(bloc.close);

      bloc.add(const AsetDiganti(JenisAset.logoPolri, '/tmp/logo.png'));
      final state =
          await bloc.stream.firstWhere((s) => s.status == AsetStatus.gagal);
      expect(state.pesan, contains('superadmin'));
      expect(service.diganti, isEmpty);
    });

    test('admin mengganti TTD → berhasil', () async {
      final service = _AsetServicePalsu();
      final bloc = AsetBloc(service, _AuthRepositoryPalsu(_admin));
      addTearDown(bloc.close);

      bloc.add(const AsetDiganti(JenisAset.ttd, '/tmp/ttd.png'));
      await bloc.stream
          .firstWhere((s) => s.status == AsetStatus.siap && s.pesan != null);
      expect(service.diganti, [JenisAset.ttd]);
    });

    test('admin mengembalikan logo cap → ditolak; TTD → berhasil',
        () async {
      final service = _AsetServicePalsu();
      final bloc = AsetBloc(service, _AuthRepositoryPalsu(_admin));
      addTearDown(bloc.close);

      bloc.add(const AsetDikembalikan(JenisAset.logoCap));
      await bloc.stream.firstWhere((s) => s.status == AsetStatus.gagal);
      expect(service.dikembalikan, isEmpty);

      bloc.add(const AsetDikembalikan(JenisAset.ttd));
      await bloc.stream
          .firstWhere((s) => s.status == AsetStatus.siap && s.pesan != null);
      expect(service.dikembalikan, [JenisAset.ttd]);
    });

    test('superadmin mengganti logo Polri → berhasil', () async {
      final service = _AsetServicePalsu();
      final bloc = AsetBloc(service, _AuthRepositoryPalsu(_superadmin));
      addTearDown(bloc.close);

      bloc.add(const AsetDiganti(JenisAset.logoPolri, '/tmp/logo.png'));
      await bloc.stream
          .firstWhere((s) => s.status == AsetStatus.siap && s.pesan != null);
      expect(service.diganti, [JenisAset.logoPolri]);
    });
  });

  group('DatabaseBloc — impor kini boleh kedua peran', () {
    test('impor berjalan tanpa gerbang superadmin', () async {
      final service = _DatabaseServicePalsu();
      final bloc = DatabaseBloc(service);
      addTearDown(bloc.close);

      bloc.add(const DatabaseImporDiminta('/tmp/cadangan.db'));
      final state = await bloc.stream
          .firstWhere((s) => s.status == DatabaseStatus.imporSelesai);
      expect(state.pesan, contains('berhasil diimpor'));
      expect(service.panggilanImpor, 1);
    });
  });
}
