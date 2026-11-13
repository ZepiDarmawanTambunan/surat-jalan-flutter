import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data/models/pengguna.dart';

/// Pembuka database SQLite aplikasi.
///
/// Tiga tabel:
/// - `surat`: arsip surat keterangan (semua kolom + varian + nomor urut +
///   mode nomor manual/otomatis).
/// - `pengaturan`: key-value untuk pengaturan penandatangan, sesi login,
///   dan path aset dokumen unggahan.
/// - `users`: akun login lokal (username + hash sandi + peran), di-seed
///   dengan dua akun dummy saat database pertama dibuat.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String namaBerkas = 'surat_jalan.db';

  /// Versi skema database saat ini. Dipakai juga oleh validasi
  /// impor: cadangan dari versi aplikasi yang LEBIH BARU (versi
  /// skema lebih besar) harus ditolak, karena membuka database
  /// berversi lebih tinggi dari yang dikenal aplikasi akan gagal
  /// di setiap akses dan membuat aplikasi tidak bisa dipakai.
  static const int versiSkema = 3;

  Database? _database;

  Future<Database> get database async {
    _database ??= await _buka();
    return _database!;
  }

  /// Path lengkap berkas database aktif.
  Future<String> pathDatabase() async {
    final dir = await getDatabasesPath();
    return p.join(dir, namaBerkas);
  }

  Future<Database> _buka() async {
    final path = await pathDatabase();
    return openDatabase(
      path,
      version: versiSkema,
      onCreate: (db, version) => createTables(db),
      onUpgrade: (db, oldVersion, newVersion) => upgradeTables(db, oldVersion),
    );
  }

  /// Menutup koneksi aktif (dipakai sebelum impor database mengganti berkas).
  Future<void> tutup() async {
    await _database?.close();
    _database = null;
  }

  /// Migrasi skema lama -> baru.
  /// v2: kolom mode nomor manual pada `surat`.
  /// v3: tabel `users` (akun login) + seed akun dummy.
  static Future<void> upgradeTables(Database db, int oldVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE surat ADD COLUMN mode_nomor TEXT NOT NULL DEFAULT 'otomatis'",
      );
      await db.execute('ALTER TABLE surat ADD COLUMN nomor_manual TEXT');
    }
    if (oldVersion < 3) {
      await _buatTabelUsers(db);
      await _seedUsers(db);
    }
  }

  /// Skema dipakai juga oleh test (database in-memory).
  static Future<void> createTables(Database db) async {
    await db.execute('''
      CREATE TABLE surat (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        varian TEXT NOT NULL,
        nomor_urut INTEGER NOT NULL,
        mode_nomor TEXT NOT NULL DEFAULT 'otomatis',
        nomor_manual TEXT,
        tanggal_terbit TEXT NOT NULL,
        nama TEXT NOT NULL,
        pekerjaan TEXT NOT NULL DEFAULT '',
        alamat TEXT NOT NULL DEFAULT '',
        no_ktp TEXT NOT NULL DEFAULT '',
        nomor_polisi TEXT NOT NULL DEFAULT '',
        merek_kendaraan TEXT NOT NULL DEFAULT '',
        jenis_kendaraan TEXT NOT NULL DEFAULT '',
        nomor_rangka TEXT NOT NULL DEFAULT '',
        nomor_mesin TEXT NOT NULL DEFAULT '',
        warna TEXT NOT NULL DEFAULT '',
        atas_nama_kendaraan TEXT NOT NULL DEFAULT '',
        alamat_kendaraan TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE pengaturan (
        kunci TEXT PRIMARY KEY,
        nilai TEXT NOT NULL
      )
    ''');
    await _buatTabelUsers(db);
    await _seedUsers(db);
  }

  static Future<void> _buatTabelUsers(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        nama_tampil TEXT NOT NULL DEFAULT '',
        aktif INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    ''');
  }

  /// Dua akun dummy bawaan (didokumentasikan di README):
  /// `superadmin`/`superadmin123` dan `admin`/`admin123`.
  /// Sandi hanya disimpan sebagai hash SHA-256.
  static Future<void> _seedUsers(Database db) async {
    final sekarang = DateTime.now().toIso8601String();
    await db.insert(
      'users',
      {
        'username': AkunKonstanta.usernameSuperadmin,
        'password_hash':
            AkunKonstanta.hashSandi(AkunKonstanta.sandiSuperadmin),
        'role': PeranPengguna.superadmin.kode,
        'nama_tampil': AkunKonstanta.namaSuperadmin,
        'aktif': 1,
        'created_at': sekarang,
        'updated_at': sekarang,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await db.insert(
      'users',
      {
        'username': AkunKonstanta.usernameAdmin,
        'password_hash': AkunKonstanta.hashSandi(AkunKonstanta.sandiAdmin),
        'role': PeranPengguna.admin.kode,
        'nama_tampil': AkunKonstanta.namaAdmin,
        'aktif': 1,
        'created_at': sekarang,
        'updated_at': sekarang,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }
}
