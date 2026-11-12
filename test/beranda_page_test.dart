import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surat_jalan/data/datasources/surat_local_datasource.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/repositories/surat_repository.dart';
import 'package:surat_jalan/features/arsip/bloc/arsip_bloc.dart';
import 'package:surat_jalan/features/beranda/pages/beranda_page.dart';
import 'package:surat_jalan/features/surat/bloc/buat_surat_bloc.dart';

class _SuratRepositoryPalsu extends SuratRepository {
  _SuratRepositoryPalsu() : super(SuratLocalDatasource());

  @override
  Future<int> nomorBerikutnya(int tahun) async => 3;

  @override
  Future<List<Surat>> semuaSurat() async => const [];
}

void main() {
  testWidgets('beranda ringkas: fungsi utama, alur 4 langkah, kartu nomor',
      (tester) async {
    final repo = _SuratRepositoryPalsu();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    BuatSuratBloc(repo)..add(const BuatSuratDimuat()),
              ),
              BlocProvider(
                create: (_) => ArsipBloc(repo)..add(const ArsipDimuat()),
              ),
            ],
            child: BerandaPage(onNavigasi: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Buat surat keterangan, unduh jadi PDF, tersimpan di arsip. Otomatis.',
      ),
      findsOneWidget,
    );
    expect(find.text('Isi Data'), findsOneWidget);
    expect(find.text('Pilih SJJ / SIJ'), findsOneWidget);
    expect(find.text('Pratinjau & Unduh'), findsOneWidget);
    expect(find.text('Masuk Arsip'), findsOneWidget);
    expect(find.textContaining('/ 003 /'), findsOneWidget);
    expect(find.text('Arsip: 0 surat tersimpan'), findsOneWidget);
  });
}
