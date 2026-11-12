import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:surat_jalan/core/database/app_database.dart';

/// Database SQLite in-memory (ffi) dengan skema aplikasi, untuk test.
Future<Database> buatDbUji() {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, version) => AppDatabase.createTables(db),
    ),
  );
}
