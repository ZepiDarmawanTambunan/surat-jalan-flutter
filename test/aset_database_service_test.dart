import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:surat_jalan/core/database/app_database.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/services/aset_service.dart';
import 'package:surat_jalan/data/services/database_service.dart';

import 'helpers/test_database.dart';

void main() {
  group('validasi magic bytes gambar (AsetService)', () {
    test('PNG, JPEG, WebP diterima; teks & berkas pendek ditolak', () {
      expect(
        AsetService.berkasGambarValid(
          [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0],
        ),
        isTrue,
      );
      expect(
        AsetService.berkasGambarValid(
          [0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0, 0, 0, 0, 0],
        ),
        isTrue,
      );
      expect(
        AsetService.berkasGambarValid(
          [
            0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, //
            0x57, 0x45, 0x42, 0x50, 0, 0, 0, 0,
          ],
        ),
        isTrue,
      );
      expect(
        AsetService.berkasGambarValid('ini bukan gambar'.codeUnits),
        isFalse,
      );
      expect(AsetService.berkasGambarValid([0x89, 0x50]), isFalse);
    });

    test('aset bawaan hasil olahan lolos validasi gambar', () async {
      for (final nama in [
        'logo_polri.png',
        'logo_ditlantas.png',
        'logo_cap.png',
        'ttd.png',
        'bg_watermark.png',
        'logo_qr.png',
      ]) {
        final bytes = await File('assets/dokumen/$nama').readAsBytes();
        expect(
          AsetService.berkasGambarValid(bytes),
          isTrue,
          reason: '$nama harus PNG valid',
        );
      }
    });
  });

  group('validasi header impor database', () {
    test('header "SQLite format 3" diterima, lainnya ditolak', () {
      final kepala = 'SQLite format 3\u0000'.codeUnits;
      expect(DatabaseService.headerSqliteValid(kepala), isTrue);
      expect(
        DatabaseService.headerSqliteValid(
          [0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        ),
        isFalse,
      );
      expect(DatabaseService.headerSqliteValid([1, 2, 3]), isFalse);
    });
  });

  group('skema database v3', () {
    test('tabel surat punya kolom mode_nomor & nomor_manual', () async {
      final db = await buatDbUji();
      addTearDown(db.close);
      final kolom = await db.rawQuery('PRAGMA table_info(surat)');
      final nama = kolom.map((c) => c['name']).toSet();
      expect(nama, containsAll(['mode_nomor', 'nomor_manual']));
    });

    test('tabel users dibuat beserta dua akun dummy (seed)', () async {
      final db = await buatDbUji();
      addTearDown(db.close);
      final users = await db.query('users', orderBy: 'id');
      expect(users.length, 2);
      expect(users[0]['username'], 'superadmin');
      expect(users[0]['role'], 'superadmin');
      expect(users[1]['username'], 'admin');
      expect(users[1]['role'], 'admin');
      // Sandi tersimpan sebagai hash SHA-256, bukan teks biasa.
      expect(users[0]['password_hash'], isNot(contains('superadmin123')));
      expect(users[1]['password_hash'], isNot(contains('admin123')));
    });

    test('migrasi v1 -> v3 menambah kolom & tabel users, data lama utuh',
        () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('sj_migrasi');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/lama.db';

      // Buat skema v1 (tanpa kolom mode nomor).
      var db = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE surat (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                varian TEXT NOT NULL,
                nomor_urut INTEGER NOT NULL,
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
            await db.insert('surat', {
              'varian': 'SJJ',
              'nomor_urut': 5,
              'tanggal_terbit': '2026-11-12T08:00:00.000',
              'nama': 'DATA LAMA',
              'created_at': '2026-11-12T08:00:00.000',
              'updated_at': '2026-11-12T08:00:00.000',
            });
          },
        ),
      );
      await db.close();

      // Buka sebagai v3 -> migrasi berjalan.
      db = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) => AppDatabase.createTables(db),
          onUpgrade: (db, oldV, _) => AppDatabase.upgradeTables(db, oldV),
        ),
      );
      addTearDown(db.close);
      final rows = await db.query('surat');
      expect(rows.length, 1);
      final surat = Surat.fromMap(rows.first);
      expect(surat.nama, 'DATA LAMA');
      expect(surat.modeNomor, ModeNomor.otomatis);
      expect(surat.nomorTampil, '/ 005 / XI / 2026 / LANTAS');
      // Akun dummy ikut dibuat oleh migrasi v3.
      final users = await db.query('users');
      expect(users.length, 2);
    });
  });

  group('perataan watermark (AsetService.ratakanDiAtasPutih)', () {
    test('PNG beralpha rendah menjadi opak di atas putih, pola utuh',
        () async {
      // Tiru gambar watermark asli dari DOCX: biru muda
      // (205, 220, 255) dengan alpha rendah 0x20 (32/255).
      final perekam = ui.PictureRecorder();
      final kanvas = ui.Canvas(perekam);
      kanvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 8, 8),
        ui.Paint()..color = const ui.Color(0x20CDDCFF),
      );
      final sumber = await perekam.endRecording().toImage(8, 8);
      final dataSumber =
          await sumber.toByteData(format: ui.ImageByteFormat.png);
      sumber.dispose();

      final rata = await AsetService.ratakanDiAtasPutih(
        dataSumber!.buffer.asUint8List(),
      );

      final codec = await ui.instantiateImageCodec(rata);
      final bingkai = await codec.getNextFrame();
      final hasil = bingkai.image;
      codec.dispose();
      expect(hasil.width, 8);
      expect(hasil.height, 8);
      final piksel =
          await hasil.toByteData(format: ui.ImageByteFormat.rawRgba);
      hasil.dispose();
      // Piksel pertama: alpha penuh 255, dan warnanya ramuan di
      // atas putih: R ≈ 205*(32/255)+255*(223/255) ≈ 249,
      // G ≈ 251, B tetap 255.
      expect(piksel!.getUint8(3), 255);
      expect(piksel.getUint8(0), closeTo(249, 6));
      expect(piksel.getUint8(1), closeTo(251, 6));
      expect(piksel.getUint8(2), 255);
    });
  });
}
