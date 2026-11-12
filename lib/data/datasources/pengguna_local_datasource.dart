import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/pengguna.dart';

/// Datasource lokal (sqflite) untuk tabel `users`.
class PenggunaLocalDatasource {
  PenggunaLocalDatasource({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<Database> get _db => _databaseProvider();

  Future<Pengguna?> cariByUsername(String username) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Pengguna.fromMap(rows.first);
  }

  Future<Pengguna?> cariById(int id) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Pengguna.fromMap(rows.first);
  }

  Future<void> perbaruiHashSandi(int id, String passwordHash) async {
    final db = await _db;
    await db.update(
      'users',
      {
        'password_hash': passwordHash,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
