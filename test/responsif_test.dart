// Uji responsif UI/UX: shell + semua halaman dirender di ukuran
// HP (360dp), tablet (800dp), dan layar lebar (1280dp) tanpa error
// layout (overflow), dengan kerangka navigasi yang sesuai kelas
// lebarnya — HP: navigasi bawah + drawer, tablet: NavigationRail,
// lebar: sidebar tetap.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surat_jalan/app.dart';
import 'package:surat_jalan/data/datasources/pengaturan_local_datasource.dart';
import 'package:surat_jalan/data/datasources/pengguna_local_datasource.dart';
import 'package:surat_jalan/data/datasources/surat_local_datasource.dart';
import 'package:surat_jalan/data/models/pengaturan.dart';
import 'package:surat_jalan/data/models/pengguna.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/repositories/auth_repository.dart';
import 'package:surat_jalan/data/repositories/pengaturan_repository.dart';
import 'package:surat_jalan/data/repositories/surat_repository.dart';
import 'package:surat_jalan/data/services/aset_service.dart';
import 'package:surat_jalan/data/services/database_service.dart';
import 'package:surat_jalan/data/services/pdf_service.dart';

class _PengaturanRepositoryPalsu extends PengaturanRepository {
  _PengaturanRepositoryPalsu() : super(PengaturanLocalDatasource());
  @override
  Future<Pengaturan> ambil() async => const Pengaturan();
  @override
  Future<String?> ambilNilai(String kunci) async => null;
  @override
  Future<void> simpan(Pengaturan pengaturan) async {}
  @override
  Future<void> simpanNilai(String kunci, String nilai) async {}
  @override
  Future<void> hapusNilai(String kunci) async {}
}

class _AuthRepositoryPalsu extends AuthRepository {
  _AuthRepositoryPalsu(this._sesi)
      : super(PenggunaLocalDatasource(), _PengaturanRepositoryPalsu());
  Pengguna? _sesi;
  @override
  Future<Pengguna?> sesiSaatIni() async => _sesi;
  @override
  Future<Pengguna> masuk(String username, String sandi) async => _sesi!;
  @override
  Future<void> keluar() async => _sesi = null;
  @override
  Future<void> gantiSandi({
    required int userId,
    required String sandiLama,
    required String sandiBaru,
  }) async {}
}

class _SuratRepositoryPalsu extends SuratRepository {
  _SuratRepositoryPalsu() : super(SuratLocalDatasource());
  @override
  Future<int> nomorBerikutnya(int tahun) async => 1025;
  @override
  Future<List<Surat>> semuaSurat() async => [
        Surat(
          id: 1,
          varian: VarianSurat.sjj,
          nomorUrut: 1024,
          tanggalTerbit: DateTime(2026, 11, 11),
          nama: 'WAKIJAN',
          pekerjaan: 'KARYAWAN SWASTA',
          alamat: 'PT. NUBIKA JAYA DESA SISUMUT',
          noKtp: '1207020101770009',
          nomorPolisi: 'BK 1154 YQ',
          merekKendaraan: 'TOYOTA / AVANZA 1.3 E M/T',
          jenisKendaraan: 'MOBIL PENUMPANG',
          nomorRangka: 'MHKM5EA2JFJ004097',
          nomorMesin: '1NRF041107',
          warna: 'SILVER METALIK',
          atasNamaKendaraan: 'JAINAL ABIDIN',
          alamatKendaraan: 'UJUNG BANDAR',
        ),
      ];
}

const _superadmin = Pengguna(
  id: 1,
  username: 'superadmin',
  passwordHash: 'hash',
  peran: PeranPengguna.superadmin,
  namaTampil: 'Superadmin Ditlantas',
);

Widget _app() {
  final pengaturanRepository = _PengaturanRepositoryPalsu();
  return SuratJalanApp(
    suratRepository: _SuratRepositoryPalsu(),
    pengaturanRepository: pengaturanRepository,
    authRepository: _AuthRepositoryPalsu(_superadmin),
    pdfService: PdfService(),
    asetService: AsetService(pengaturanRepository),
    databaseService: DatabaseService(),
  );
}

void main() {
  for (final ukuran in [
    const Size(360, 800),
    const Size(800, 1280),
    const Size(1280, 800),
  ]) {
    testWidgets('tanpa overflow di ${ukuran.width}x${ukuran.height}',
        (tester) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'Beranda di lebar ${ukuran.width}');
      // Kerangka navigasi sesuai kelas lebar.
      if (ukuran.width < 600) {
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
      } else if (ukuran.width < 1024) {
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      } else {
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(NavigationRail), findsNothing);
        expect(find.text('SURAT JALAN'), findsWidgets);
      }
      for (final label in ['Buat Surat', 'Arsip', 'Pengaturan', 'Beranda']) {
        final finder = find.text(label).last;
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: '$label di lebar ${ukuran.width}');
      }
      // Khusus HP: drawer berisi sidebar yang sama — buka dan
      // pastikan isinya (termasuk kartu pengguna) tidak overflow.
      if (ukuran.width < 600) {
        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'Drawer sidebar di lebar ${ukuran.width}');
        expect(find.text('Ganti Sandi'), findsWidgets);
      }
    });
  }

  testWidgets('login tanpa overflow di 360x800', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final pengaturanRepository = _PengaturanRepositoryPalsu();
    await tester.pumpWidget(
      SuratJalanApp(
        suratRepository: _SuratRepositoryPalsu(),
        pengaturanRepository: pengaturanRepository,
        authRepository: _AuthRepositoryPalsu(null),
        pdfService: PdfService(),
        asetService: AsetService(pengaturanRepository),
        databaseService: DatabaseService(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
