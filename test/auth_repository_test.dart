import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:surat_jalan/data/datasources/pengaturan_local_datasource.dart';
import 'package:surat_jalan/data/datasources/pengguna_local_datasource.dart';
import 'package:surat_jalan/data/models/pengguna.dart';
import 'package:surat_jalan/data/repositories/auth_repository.dart';
import 'package:surat_jalan/data/repositories/pengaturan_repository.dart';

import 'helpers/test_database.dart';

void main() {
  late Database db;
  late AuthRepository repository;

  setUp(() async {
    db = await buatDbUji();
    final pengaturanRepository = PengaturanRepository(
      PengaturanLocalDatasource(databaseProvider: () async => db),
    );
    repository = AuthRepository(
      PenggunaLocalDatasource(databaseProvider: () async => db),
      pengaturanRepository,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('akun dummy ter-seed: superadmin & admin ada di tabel users',
      () async {
    final rows = await db.query('users', orderBy: 'username');
    expect(rows.map((r) => r['username']), ['admin', 'superadmin']);
  });

  test('login superadmin dengan sandi benar berhasil + sesi tersimpan',
      () async {
    final pengguna = await repository.masuk(
      AkunKonstanta.usernameSuperadmin,
      AkunKonstanta.sandiSuperadmin,
    );
    expect(pengguna.peran, PeranPengguna.superadmin);
    expect(pengguna.namaTampil, AkunKonstanta.namaSuperadmin);

    final sesi = await repository.sesiSaatIni();
    expect(sesi?.id, pengguna.id);
    expect(sesi?.username, AkunKonstanta.usernameSuperadmin);
  });

  test('login admin dengan sandi benar berhasil berperan admin', () async {
    final pengguna = await repository.masuk(
      AkunKonstanta.usernameAdmin,
      AkunKonstanta.sandiAdmin,
    );
    expect(pengguna.peran, PeranPengguna.admin);
  });

  test('login dengan sandi salah ditolak dengan pesan jelas', () async {
    await expectLater(
      repository.masuk(AkunKonstanta.usernameAdmin, 'bukan-sandi'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.pesan,
          'pesan',
          contains('salah'),
        ),
      ),
    );
    // Tidak ada sesi yang tersimpan setelah gagal.
    expect(await repository.sesiSaatIni(), isNull);
  });

  test('login username tidak dikenal ditolak', () async {
    await expectLater(
      repository.masuk('tidakada', 'apapun123'),
      throwsA(isA<AuthException>()),
    );
  });

  test('sandi tersimpan sebagai hash SHA-256, bukan plaintext', () async {
    final rows = await db.query('users');
    for (final row in rows) {
      final hash = row['password_hash'] as String;
      expect(hash.length, 64); // hex SHA-256
      expect(hash, isNot(contains('123')));
    }
    final superadmin = rows.firstWhere(
      (r) => r['username'] == AkunKonstanta.usernameSuperadmin,
    );
    expect(
      superadmin['password_hash'],
      AkunKonstanta.hashSandi(AkunKonstanta.sandiSuperadmin),
    );
  });

  test('keluar menghapus sesi', () async {
    await repository.masuk(
      AkunKonstanta.usernameAdmin,
      AkunKonstanta.sandiAdmin,
    );
    expect(await repository.sesiSaatIni(), isNotNull);
    await repository.keluar();
    expect(await repository.sesiSaatIni(), isNull);
  });

  test('gantiSandi: sandi lama salah ditolak, yang benar mengganti',
      () async {
    final pengguna = await repository.masuk(
      AkunKonstanta.usernameAdmin,
      AkunKonstanta.sandiAdmin,
    );
    await expectLater(
      repository.gantiSandi(
        userId: pengguna.id!,
        sandiLama: 'salah-total',
        sandiBaru: 'sandi-baru-1',
      ),
      throwsA(isA<AuthException>()),
    );
    await repository.gantiSandi(
      userId: pengguna.id!,
      sandiLama: AkunKonstanta.sandiAdmin,
      sandiBaru: 'sandi-baru-1',
    );
    await repository.keluar();
    await expectLater(
      repository.masuk(AkunKonstanta.usernameAdmin, AkunKonstanta.sandiAdmin),
      throwsA(isA<AuthException>()),
    );
    final masukLagi = await repository.masuk(
      AkunKonstanta.usernameAdmin,
      'sandi-baru-1',
    );
    expect(masukLagi.id, pengguna.id);
  });
}
