import 'package:flutter/material.dart';

import 'app.dart';
import 'data/datasources/pengaturan_local_datasource.dart';
import 'data/datasources/pengguna_local_datasource.dart';
import 'data/datasources/surat_local_datasource.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/pengaturan_repository.dart';
import 'data/repositories/surat_repository.dart';
import 'data/services/aset_service.dart';
import 'data/services/database_service.dart';
import 'data/services/pdf_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Rakit lapisan: Datasource (sqflite) → Repository → Service/Bloc.
  final suratRepository = SuratRepository(SuratLocalDatasource());
  final pengaturanRepository =
      PengaturanRepository(PengaturanLocalDatasource());
  final authRepository = AuthRepository(
    PenggunaLocalDatasource(),
    pengaturanRepository,
  );
  final pdfService = PdfService();
  final asetService = AsetService(pengaturanRepository);
  final databaseService = DatabaseService();

  runApp(
    SuratJalanApp(
      suratRepository: suratRepository,
      pengaturanRepository: pengaturanRepository,
      authRepository: authRepository,
      pdfService: pdfService,
      asetService: asetService,
      databaseService: databaseService,
    ),
  );
}
