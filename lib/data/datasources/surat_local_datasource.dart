import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../models/surat.dart';

/// Datasource lokal (sqflite) untuk tabel `surat`.
class SuratLocalDatasource {
  SuratLocalDatasource({Future<Database> Function()? databaseProvider})
      : _databaseProvider =
            databaseProvider ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _databaseProvider;

  Future<Database> get _db => _databaseProvider();

  Future<Surat> insert(Surat surat) async {
    final db = await _db;
    final id = await db.insert('surat', surat.toMap());
    return surat.copyWith(id: id);
  }

  Future<Surat?> getById(int id) async {
    final db = await _db;
    final rows = await db.query('surat', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Surat.fromMap(rows.first);
  }

  /// Semua surat, terbaru dulu.
  Future<List<Surat>> getAll() async {
    final db = await _db;
    final rows = await db.query(
      'surat',
      orderBy: 'tanggal_terbit DESC, id DESC',
    );
    return rows.map(Surat.fromMap).toList();
  }

  /// Nomor urut terbesar pada tahun terbit tertentu (0 bila belum ada).
  Future<int> maxNomorUrut(int tahun) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT MAX(nomor_urut) AS maks FROM surat '
      "WHERE strftime('%Y', tanggal_terbit) = ?",
      [tahun.toString()],
    );
    final maks = rows.first['maks'];
    return maks is int ? maks : 0;
  }

  Future<void> delete(int id) async {
    final db = await _db;
    await db.delete('surat', where: 'id = ?', whereArgs: [id]);
  }
}
