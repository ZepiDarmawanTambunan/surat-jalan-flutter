import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';

/// Datasource lokal (sqflite) untuk tabel `pengaturan` (key-value).
class PengaturanLocalDatasource {
  PengaturanLocalDatasource({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<Database> get _db => _databaseProvider();

  Future<Map<String, String>> getAll() async {
    final db = await _db;
    final rows = await db.query('pengaturan');
    return {
      for (final row in rows)
        row['kunci'] as String: row['nilai'] as String,
    };
  }

  Future<void> setAll(Map<String, String> keyValue) async {
    final db = await _db;
    final batch = db.batch();
    keyValue.forEach((kunci, nilai) {
      batch.insert(
        'pengaturan',
        {'kunci': kunci, 'nilai': nilai},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    await batch.commit(noResult: true);
  }

  Future<String?> getNilai(String kunci) async {
    final db = await _db;
    final rows = await db.query(
      'pengaturan',
      where: 'kunci = ?',
      whereArgs: [kunci],
    );
    if (rows.isEmpty) return null;
    return rows.first['nilai'] as String;
  }

  Future<void> setNilai(String kunci, String nilai) async {
    final db = await _db;
    await db.insert(
      'pengaturan',
      {'kunci': kunci, 'nilai': nilai},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> hapusNilai(String kunci) async {
    final db = await _db;
    await db.delete('pengaturan', where: 'kunci = ?', whereArgs: [kunci]);
  }
}
