import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';

/// Service ekspor & impor berkas database SQLite aplikasi.
///
/// - Ekspor: menyalin berkas .db aktif ke folder cadangan aplikasi
///   (lalu dibagikan dari sana), dan dump teks .sql sebagai pelengkap.
/// - Impor: memvalidasi berkas .db pilihan (header SQLite + tabel
///   `surat`), lalu mengganti berkas aktif setelah koneksi ditutup.
class DatabaseService {
  static const String namaEksporDb = 'surat_jalan_backup.db';
  static const String namaEksporSql = 'surat_jalan_dump.sql';

  Future<Directory> _folderCadangan() async {
    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(docs.path, 'cadangan'));
    await folder.create(recursive: true);
    return folder;
  }

  /// Memeriksa 16 byte pertama berkas: "SQLite format 3\0".
  static bool headerSqliteValid(List<int> bytes) {
    const header = [
      0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66, //
      0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00,
    ];
    if (bytes.length < header.length) return false;
    for (var i = 0; i < header.length; i++) {
      if (bytes[i] != header[i]) return false;
    }
    return true;
  }

  /// Menyalin database aktif menjadi berkas cadangan .db.
  /// Mengembalikan berkas hasil ekspor.
  Future<File> eksporDb() async {
    final db = await AppDatabase.instance.database;
    // Pastikan semua transaksi tertulis ke berkas utama.
    await db.execute('PRAGMA wal_checkpoint(FULL)');
    final sumber = File(await AppDatabase.instance.pathDatabase());
    final folder = await _folderCadangan();
    final tujuan = File(p.join(folder.path, namaEksporDb));
    await sumber.copy(tujuan.path);
    return tujuan;
  }

  /// Membuat dump teks .sql (skema + INSERT) dari database aktif.
  /// Mengembalikan berkas hasil ekspor.
  Future<File> eksporSql() async {
    final db = await AppDatabase.instance.database;
    final buffer = StringBuffer()
      ..writeln('-- Dump database aplikasi Surat Jalan')
      ..writeln('-- Dibuat: ${DateTime.now().toIso8601String()}')
      ..writeln('BEGIN TRANSACTION;');

    final skema = await db.rawQuery(
      "SELECT sql FROM sqlite_master "
      "WHERE type = 'table' AND name IN ('surat', 'pengaturan', 'users') "
      'ORDER BY name',
    );
    for (final baris in skema) {
      buffer.writeln('${baris['sql']};');
    }

    Future<void> dumpTabel(String tabel) async {
      final rows = await db.query(tabel);
      for (final row in rows) {
        final kolom = row.keys.join(', ');
        final nilai = row.values.map(_literalSql).join(', ');
        buffer.writeln('INSERT INTO $tabel ($kolom) VALUES ($nilai);');
      }
    }

    await dumpTabel('surat');
    await dumpTabel('pengaturan');
    // Tabel users mungkin belum ada pada cadangan skema lama.
    final adaUsers = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'users'",
    );
    if (adaUsers.isNotEmpty) await dumpTabel('users');
    buffer.writeln('COMMIT;');

    final folder = await _folderCadangan();
    final tujuan = File(p.join(folder.path, namaEksporSql));
    await tujuan.writeAsString(buffer.toString(), flush: true);
    return tujuan;
  }

  String _literalSql(Object? nilai) {
    if (nilai == null) return 'NULL';
    if (nilai is num) return nilai.toString();
    return "'${nilai.toString().replaceAll("'", "''")}'";
  }

  /// Memvalidasi berkas calon impor. Mengembalikan pesan kesalahan
  /// atau null bila valid. Pemeriksaan:
  /// 1. Header SQLite benar.
  /// 2. Tabel `surat` DAN `pengaturan` ada — database asing yang
  ///    kebetulan punya tabel `surat` saja akan membuat aplikasi
  ///    gagal membuka data setelah diganti.
  /// 3. `PRAGMA user_version` di antara 1 dan [AppDatabase.versiSkema]
  ///    — cadangan dari versi aplikasi yang lebih baru tidak bisa
  ///    dibuka aplikasi ini (SQLite menolak penurunan versi) dan
  ///    akan mengunci aplikasi bila dipaksakan.
  Future<String?> validasiImpor(String path) async {
    final berkas = File(path);
    if (!await berkas.exists()) return 'Berkas tidak ditemukan.';
    try {
      final kepala = await berkas.openRead(0, 16).expand((e) => e).toList();
      if (!headerSqliteValid(kepala)) {
        return 'Berkas bukan database SQLite yang valid.';
      }
    } catch (e) {
      return 'Berkas tidak bisa dibaca: $e';
    }
    Database? db;
    try {
      db = await openDatabase(path, readOnly: true);
      final tabel = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name IN ('surat', 'pengaturan')",
      );
      final namaTabel = tabel.map((t) => t['name']).toSet();
      if (!namaTabel.contains('surat')) {
        return 'Database tidak memiliki tabel surat — bukan cadangan '
            'aplikasi Surat Jalan.';
      }
      if (!namaTabel.contains('pengaturan')) {
        return 'Database tidak memiliki tabel pengaturan — bukan '
            'cadangan aplikasi Surat Jalan yang lengkap.';
      }
      final versiBaris = await db.rawQuery('PRAGMA user_version');
      final versi = versiBaris.first.values.first;
      final versiInt = versi is int ? versi : 0;
      if (versiInt < 1) {
        return 'Versi database tidak dikenal — bukan cadangan '
            'aplikasi Surat Jalan.';
      }
      if (versiInt > AppDatabase.versiSkema) {
        return 'Cadangan ini dibuat oleh versi aplikasi yang lebih '
            'baru (versi data $versiInt > ${AppDatabase.versiSkema}). '
            'Perbarui aplikasi dulu, lalu impor lagi.';
      }
      return null;
    } catch (e) {
      return 'Berkas database rusak / tidak bisa dibuka: $e';
    } finally {
      await db?.close();
    }
  }

  /// Mengganti database aktif dengan berkas [path] yang sudah divalidasi.
  /// Semua data saat ini tertimpa. Koneksi dibuka ulang setelahnya
  /// (lazy, pada akses berikutnya) dan migrasi skema berjalan otomatis.
  ///
  /// Penggantian dilakukan lewat berkas sementara + rename: bila
  /// penyalinan gagal di tengah jalan (mis. ruang penyimpanan
  /// habis), database aktif yang lama TIDAK ikut rusak — berkas
  /// tujuan hanya diganti setelah salinan lengkap berhasil dibuat.
  Future<void> imporDb(String path) async {
    await AppDatabase.instance.tutup();
    final tujuan = await AppDatabase.instance.pathDatabase();
    final sementara = File('$tujuan.impor-sementara');
    try {
      await File(path).copy(sementara.path);
      await sementara.rename(tujuan);
    } catch (_) {
      if (await sementara.exists()) await sementara.delete();
      rethrow;
    }
    // Berkas jurnal sisa dari database lama harus dibuang.
    for (final sufiks in ['-wal', '-shm', '-journal']) {
      final sisa = File('$tujuan$sufiks');
      if (await sisa.exists()) await sisa.delete();
    }
  }
}
