import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:surat_jalan/features/arsip/bloc/arsip_bloc.dart';
import 'package:surat_jalan/features/auth/bloc/auth_bloc.dart';
import 'package:surat_jalan/features/pengaturan/bloc/aset_bloc.dart';
import 'package:surat_jalan/features/pengaturan/bloc/database_bloc.dart';
import 'package:surat_jalan/features/pengaturan/bloc/pengaturan_bloc.dart';
import 'package:surat_jalan/features/pengaturan/pages/pengaturan_page.dart';
import 'package:surat_jalan/features/surat/bloc/buat_surat_bloc.dart';

// Repository palsu in-memory (pola sama seperti menu_peran_test):
// widget test tidak menyentuh database asli.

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

  final Pengguna? _sesi;

  @override
  Future<Pengguna?> sesiSaatIni() async => _sesi;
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

Widget _bungkus(Pengguna sesi) {
  final pengaturanRepo = _PengaturanRepositoryPalsu();
  final authRepo = _AuthRepositoryPalsu(sesi);
  final suratRepo = _SuratRepositoryPalsu();
  return MaterialApp(
    home: Scaffold(
      body: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                AuthBloc(authRepo)..add(const AuthSesiDiperiksa()),
          ),
          BlocProvider(
            create: (_) => PengaturanBloc(pengaturanRepo, authRepo)
              ..add(const PengaturanDimuat()),
          ),
          BlocProvider(
            create: (_) =>
                AsetBloc(AsetService(pengaturanRepo), authRepo)
                  ..add(const AsetDimuat()),
          ),
          BlocProvider(create: (_) => DatabaseBloc(DatabaseService())),
          BlocProvider(create: (_) => ArsipBloc(suratRepo)),
          BlocProvider(create: (_) => BuatSuratBloc(suratRepo)),
        ],
        child: const PengaturanPage(),
      ),
    ),
  );
}

Future<void> _tampilkan(WidgetTester tester, Pengguna sesi) async {
  tester.view.physicalSize = const Size(1100, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_bungkus(sesi));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'admin: hanya Penandatangan, Aset Tanda Tangan (TTD), dan Database',
      (tester) async {
    await _tampilkan(tester, _penggunaAdmin);

    // Seksi yang boleh untuk admin.
    expect(find.text('Penandatangan'), findsOneWidget);
    expect(find.text('Nama penandatangan'), findsOneWidget);
    expect(find.text('Pangkat / NRP'), findsOneWidget);
    expect(find.text('Jabatan'), findsOneWidget);
    expect(find.text('Baris a.n. (atas nama)'), findsOneWidget);
    expect(find.text('Simpan Penandatangan'), findsOneWidget);
    expect(find.text('Aset tanda tangan'), findsOneWidget);
    expect(find.text('Tanda Tangan'), findsOneWidget);
    expect(find.text('Ekspor Database (.db)'), findsOneWidget);
    expect(find.text('Ekspor Dump SQL (.sql)'), findsOneWidget);
    expect(find.text('Impor Database (.db)'), findsOneWidget);

    // Seksi khusus superadmin TIDAK dirender sama sekali.
    expect(find.text('Kop surat'), findsNothing);
    expect(find.text('Nama Daerah (dirender: DAERAH ...)'), findsNothing);
    expect(find.text('Alamat Kantor'), findsNothing);
    expect(find.text('Simpan Kop Surat'), findsNothing);
    expect(find.text('Aset dokumen'), findsNothing);
    expect(find.text('Logo Polri'), findsNothing);
    expect(find.text('Logo Ditlantas'), findsNothing);
    expect(find.text('Logo Cap / Stempel'), findsNothing);
    expect(find.text('Background Watermark'), findsNothing);
  });

  testWidgets('superadmin: semua seksi tampil lengkap', (tester) async {
    await _tampilkan(tester, _penggunaSuperadmin);

    expect(find.text('Kop surat'), findsOneWidget);
    expect(find.text('Nama Daerah (dirender: DAERAH ...)'), findsOneWidget);
    expect(find.text('Alamat Kantor'), findsOneWidget);
    expect(find.text('Simpan Kop Surat'), findsOneWidget);
    expect(find.text('Penandatangan'), findsOneWidget);
    expect(find.text('Simpan Penandatangan'), findsOneWidget);
    expect(find.text('Aset dokumen'), findsOneWidget);
    expect(find.text('Logo Polri'), findsOneWidget);
    expect(find.text('Logo Ditlantas'), findsOneWidget);
    expect(find.text('Logo Cap / Stempel'), findsOneWidget);
    expect(find.text('Tanda Tangan'), findsOneWidget);
    expect(find.text('Background Watermark'), findsOneWidget);
    expect(find.text('Ekspor Database (.db)'), findsOneWidget);
    expect(find.text('Impor Database (.db)'), findsOneWidget);
  });
}
