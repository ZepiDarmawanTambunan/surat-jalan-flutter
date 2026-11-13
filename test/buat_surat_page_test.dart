import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surat_jalan/core/utils/format_id.dart';
import 'package:surat_jalan/data/datasources/pengaturan_local_datasource.dart';
import 'package:surat_jalan/data/datasources/surat_local_datasource.dart';
import 'package:surat_jalan/data/models/pengaturan.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/repositories/pengaturan_repository.dart';
import 'package:surat_jalan/data/repositories/surat_repository.dart';
import 'package:surat_jalan/data/services/aset_service.dart';
import 'package:surat_jalan/data/services/pdf_service.dart';
import 'package:surat_jalan/features/arsip/bloc/arsip_bloc.dart';
import 'package:surat_jalan/features/surat/bloc/buat_surat_bloc.dart';
import 'package:surat_jalan/features/surat/pages/buat_surat_page.dart';

class _SuratRepositoryPalsu extends SuratRepository {
  _SuratRepositoryPalsu() : super(SuratLocalDatasource());

  int _nomor = 7;
  SuratDraft? draftTerakhir;

  @override
  Future<int> nomorBerikutnya(int tahun) async => _nomor;

  @override
  Future<List<Surat>> semuaSurat() async => const [];

  @override
  Future<Surat> buatSurat(SuratDraft draft) async {
    draftTerakhir = draft;
    final sekarang = WaktuJakarta.now();
    final manual = draft.modeNomor == ModeNomor.manual;
    final surat = Surat(
      id: 99,
      varian: draft.varian,
      nomorUrut: manual ? 0 : _nomor,
      modeNomor: draft.modeNomor,
      nomorManual: manual ? draft.nomorManual : null,
      tanggalTerbit: sekarang,
      nama: draft.nama,
      nomorPolisi: draft.nomorPolisi,
    );
    // Mode manual tidak memakan nomor urut otomatis.
    if (!manual) _nomor++;
    return surat;
  }
}

class _PengaturanRepositoryPalsu extends PengaturanRepository {
  _PengaturanRepositoryPalsu() : super(PengaturanLocalDatasource());

  @override
  Future<Pengaturan> ambil() async => const Pengaturan();

  // AsetService (dipakai halaman pratinjau) membaca nilai per kunci —
  // jangan sampai jatuh ke datasource/database asli di test.
  @override
  Future<String?> ambilNilai(String kunci) async => null;

  @override
  Future<void> simpanNilai(String kunci, String nilai) async {}

  @override
  Future<void> hapusNilai(String kunci) async {}
}

void main() {
  Widget bungkus({_SuratRepositoryPalsu? suratRepo}) {
    final repo = suratRepo ?? _SuratRepositoryPalsu();
    // Tipe dasar eksplisit agar RepositoryProvider mendaftarkan
    // Provider<PengaturanRepository> (bukan tipe subkelas palsu).
    final PengaturanRepository pengaturanRepo = _PengaturanRepositoryPalsu();
    // Provider di atas MaterialApp (seperti aplikasi asli) agar route
    // pratinjau yang didorong di atasnya ikut mewarisi provider.
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => BuatSuratBloc(repo)..add(const BuatSuratDimuat()),
        ),
        BlocProvider(create: (_) => ArsipBloc(repo)),
        RepositoryProvider.value(value: pengaturanRepo),
        // Dibutuhkan halaman pratinjau yang dibuka setelah surat jadi.
        RepositoryProvider.value(value: PdfService()),
        RepositoryProvider.value(value: AsetService(pengaturanRepo)),
      ],
      child: const MaterialApp(
        home: Scaffold(body: BuatSuratPage()),
      ),
    );
  }

  testWidgets('formulir tampil dengan nomor berikutnya dari repository',
      (tester) async {
    await tester.pumpWidget(bungkus());
    await tester.pumpAndSettle();

    final hariIni = WaktuJakarta.now();
    expect(
      find.text('Nomor: / 007 / ${keRomawi(hariIni.month)} / ${hariIni.year} / LANTAS'),
      findsOneWidget,
    );
    expect(find.text('Nama *'), findsOneWidget);
    expect(find.text('a. Nomor Polisi'), findsOneWidget);
    expect(find.text('h. Alamat Kendaraan'), findsOneWidget);
    expect(find.text('SJJ — dengan barcode'), findsOneWidget);
    expect(find.text('SIJ — tanpa barcode'), findsOneWidget);
  });

  testWidgets('nama kosong menampilkan kesalahan wajib isi', (tester) async {
    await tester.pumpWidget(bungkus());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Buat Surat & Lihat PDF'));
    await tester.tap(find.text('Buat Surat & Lihat PDF'));
    await tester.pumpAndSettle();

    expect(find.text('Nama wajib diisi'), findsOneWidget);
  });

  testWidgets('mode manual menampilkan kolom nomor bebas terisi contoh',
      (tester) async {
    await tester.pumpWidget(bungkus());
    await tester.pumpAndSettle();

    expect(find.text('Nomor surat lengkap (manual)'), findsNothing);

    await tester.tap(find.text('Manual / Custom'));
    await tester.pumpAndSettle();

    expect(find.text('Nomor surat lengkap (manual)'), findsOneWidget);
    final hariIni = WaktuJakarta.now();
    expect(
      find.text(
        '/ 007 / ${keRomawi(hariIni.month)} / ${hariIni.year} / LANTAS',
      ),
      findsWidgets,
    );
  });

  testWidgets(
      'setelah surat dibuat: form kosong, varian & mode kembali bawaan, '
      'nomor berikutnya tampil terbaru', (tester) async {
    final repo = _SuratRepositoryPalsu();
    await tester.pumpWidget(bungkus(suratRepo: repo));
    await tester.pumpAndSettle();

    // skipOffstage: form berada di route bawah (offstage) selama
    // pratinjau terbuka, tetapi tetap harus bisa diasersi.
    Finder kolom(String label) => find.ancestor(
          of: find.text(label, skipOffstage: false),
          matching: find.byType(TextField, skipOffstage: false),
        );

    // Pindah ke SIJ + mode manual dulu (form masih di posisi atas)
    // agar reset-nya teruji. Tap segmen kedua lewat koordinat di dalam
    // tombol bersegmen — teks segmen bukan target tap yang andal.
    final cariVarian = find.byWidgetPredicate(
      (w) => w is SegmentedButton<VarianSurat>,
    );
    final kotakVarian = tester.getRect(cariVarian);
    await tester.tapAt(
      Offset(kotakVarian.left + kotakVarian.width * 0.75, kotakVarian.center.dy),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<SegmentedButton<VarianSurat>>(cariVarian).selected,
      {VarianSurat.sij},
    );
    final cariMode = find.byWidgetPredicate(
      (w) => w is SegmentedButton<ModeNomor>,
    );
    final kotakMode = tester.getRect(cariMode);
    await tester.tapAt(
      Offset(kotakMode.left + kotakMode.width * 0.75, kotakMode.center.dy),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nomor surat lengkap (manual)'), findsOneWidget);

    // Isi form.
    await tester.enterText(kolom('Nama *'), 'BUDI SANTOSO');
    await tester.enterText(kolom('a. Nomor Polisi'), 'BK 1234 YQ');

    await tester.ensureVisible(find.text('Buat Surat & Lihat PDF'));
    await tester.tap(find.text('Buat Surat & Lihat PDF'));
    // Bukan pumpAndSettle: PdfPreview di halaman pratinjau punya
    // animasi muat yang tidak pernah "settle". Pompa berbatas saja.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Surat tersimpan (mode manual, varian SIJ) & pratinjau terbuka
    // (judulnya memuat nomor manual yang diketik = nomor berikutnya).
    expect(repo.draftTerakhir?.modeNomor, ModeNomor.manual);
    expect(repo.draftTerakhir?.varian, VarianSurat.sij);
    final hariIni2 = WaktuJakarta.now();
    expect(
      find.text(
        'Surat / 007 / ${keRomawi(hariIni2.month)} / ${hariIni2.year} / LANTAS',
      ),
      findsOneWidget,
    );

    // Formulir di balik pratinjau SUDAH kosong & kembali bawaan.
    expect(tester.widget<TextField>(kolom('Nama *')).controller!.text, '');
    expect(
      tester.widget<TextField>(kolom('a. Nomor Polisi')).controller!.text,
      '',
    );
    expect(
      find.text('Nomor surat lengkap (manual)', skipOffstage: false),
      findsNothing,
    );
    final segVarian = tester.widget<SegmentedButton<VarianSurat>>(
      find.byWidgetPredicate(
        (w) => w is SegmentedButton<VarianSurat>,
        skipOffstage: false,
      ),
    );
    expect(segVarian.selected, {VarianSurat.sjj});
    final segMode = tester.widget<SegmentedButton<ModeNomor>>(
      find.byWidgetPredicate(
        (w) => w is SegmentedButton<ModeNomor>,
        skipOffstage: false,
      ),
    );
    expect(segMode.selected, {ModeNomor.otomatis});

    // Kembali dari pratinjau: nomor berikutnya tetap 007 karena surat
    // manual tidak memakan nomor urut otomatis.
    await tester.pageBack();
    await tester.pumpAndSettle();
    final hariIni = WaktuJakarta.now();
    expect(
      find.text(
        'Nomor: / 007 / ${keRomawi(hariIni.month)} / ${hariIni.year} / LANTAS',
      ),
      findsOneWidget,
    );
  });

  testWidgets('ketikan huruf kecil langsung menjadi HURUF BESAR di form',
      (tester) async {
    await tester.pumpWidget(bungkus());
    await tester.pumpAndSettle();

    Finder kolom(String label) => find.ancestor(
          of: find.text(label),
          matching: find.byType(TextField),
        );

    await tester.enterText(kolom('Nama *'), 'yang ping ping');
    await tester.enterText(kolom('a. Nomor Polisi'), 'bk 1517 xe');
    await tester.enterText(kolom('f. Warna'), 'putih metalik');
    await tester.pump();

    expect(
      tester.widget<TextField>(kolom('Nama *')).controller!.text,
      'YANG PING PING',
    );
    expect(
      tester.widget<TextField>(kolom('a. Nomor Polisi')).controller!.text,
      'BK 1517 XE',
    );
    expect(
      tester.widget<TextField>(kolom('f. Warna')).controller!.text,
      'PUTIH METALIK',
    );
  });

  testWidgets('kolom formulir membatasi panjang isian sesuai BatasIsian',
      (tester) async {
    await tester.pumpWidget(bungkus());
    await tester.pumpAndSettle();

    Finder kolom(String label) => find.ancestor(
          of: find.text(label),
          matching: find.byType(TextField),
        );

    // Menempel/mengetik melebihi batas: teks terpotong di batasnya
    // (penjaga formulir untuk bug muatan QR berlebih, audit ronde 2).
    await tester.enterText(kolom('Nama *'), 'A' * 200);
    await tester.enterText(kolom('a. Nomor Polisi'), 'B' * 40);
    await tester.pump();

    expect(
      tester.widget<TextField>(kolom('Nama *')).controller!.text.length,
      BatasIsian.nama,
    );
    expect(
      tester
          .widget<TextField>(kolom('a. Nomor Polisi'))
          .controller!
          .text
          .length,
      BatasIsian.nomorPolisi,
    );
  });
}
