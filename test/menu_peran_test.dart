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
import 'package:surat_jalan/widgets/menu_aplikasi.dart';

// Repository palsu in-memory: widget test tidak menyentuh database asli
// (zona FakeAsync testWidgets tidak cocok untuk IO sqflite sungguhan;
// perilaku DB asli diuji di auth_repository_test.dart).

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
  Future<Pengguna> masuk(String username, String sandi) async {
    final pengguna = _sesi;
    if (pengguna == null) {
      throw const AuthException('Username atau kata sandi salah.');
    }
    return pengguna;
  }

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
  Future<int> nomorBerikutnya(int tahun) async => 1;

  @override
  Future<List<Surat>> semuaSurat() async => const [];
}

const _penggunaAdmin = Pengguna(
  id: 2,
  username: 'admin',
  passwordHash: 'hash',
  peran: PeranPengguna.admin,
  namaTampil: 'Admin',
);

const _penggunaSuperadmin = Pengguna(
  id: 1,
  username: 'superadmin',
  passwordHash: 'hash',
  peran: PeranPengguna.superadmin,
  namaTampil: 'Superadmin',
);

Widget _buatApp(Pengguna? sesi) {
  final pengaturanRepository = _PengaturanRepositoryPalsu();
  return SuratJalanApp(
    suratRepository: _SuratRepositoryPalsu(),
    pengaturanRepository: pengaturanRepository,
    authRepository: _AuthRepositoryPalsu(sesi),
    pdfService: PdfService(),
    asetService: AsetService(pengaturanRepository),
    databaseService: DatabaseService(),
  );
}

void main() {
  group('daftar menu per peran (murni)', () {
    test('admin mendapat semua menu termasuk Pengaturan', () {
      final menu = MenuAplikasi.daftarUntuk(PeranPengguna.admin);
      expect(
        menu.map((m) => m.label),
        ['Beranda', 'Buat Surat', 'Arsip', 'Pengaturan'],
      );
      expect(menu, contains(MenuAplikasi.pengaturan));
    });

    test('superadmin mendapat semua menu termasuk Pengaturan', () {
      final menu = MenuAplikasi.daftarUntuk(PeranPengguna.superadmin);
      expect(menu, contains(MenuAplikasi.pengaturan));
      expect(menu.length, MenuAplikasi.values.length);
    });
  });

  group('shell aplikasi per sesi login', () {
    testWidgets('tanpa sesi: layar login tampil, TANPA keterangan akun '
        'dummy', (tester) async {
      await tester.pumpWidget(_buatApp(null));
      await tester.pumpAndSettle();

      expect(find.text('Masuk'), findsWidgets);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);
      expect(find.text('Beranda'), findsNothing);
      // Keterangan akun dummy tidak boleh tampil di layar login;
      // akunnya hanya terdokumentasi di README.
      expect(find.textContaining('Akun dummy'), findsNothing);
      expect(find.textContaining('superadmin123'), findsNothing);
      expect(find.textContaining('admin123'), findsNothing);
    });

    testWidgets('admin yang masuk: menu Pengaturan tampil',
        (tester) async {
      await tester.pumpWidget(_buatApp(_penggunaAdmin));
      await tester.pumpAndSettle();

      expect(find.text('Beranda'), findsWidgets);
      expect(find.text('Buat Surat'), findsWidgets);
      expect(find.text('Arsip'), findsWidgets);
      // Menu Pengaturan kini tampil juga untuk admin; isinya yang
      // dibatasi per seksi (diuji di pengaturan_page_test.dart).
      expect(find.text('Pengaturan'), findsWidgets);
    });

    testWidgets('superadmin yang masuk: menu Pengaturan tampil',
        (tester) async {
      await tester.pumpWidget(_buatApp(_penggunaSuperadmin));
      await tester.pumpAndSettle();

      expect(find.text('Pengaturan'), findsWidgets);
    });
  });
}
