import '../datasources/pengguna_local_datasource.dart';
import '../models/pengguna.dart';
import 'pengaturan_repository.dart';

/// Kesalahan autentikasi dengan pesan yang layak tampil ke pengguna.
class AuthException implements Exception {
  const AuthException(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// Repository autentikasi lokal: login username + kata sandi,
/// sesi tersimpan di tabel `pengaturan`, dan ganti kata sandi.
///
/// Lapisan: Bloc → AuthRepository → PenggunaLocalDatasource (sqflite).
class AuthRepository {
  AuthRepository(this._datasource, this._pengaturanRepository);

  final PenggunaLocalDatasource _datasource;
  final PengaturanRepository _pengaturanRepository;

  /// Pengguna dari sesi tersimpan; null bila belum masuk, sesi basi,
  /// atau akunnya sudah nonaktif.
  Future<Pengguna?> sesiSaatIni() async {
    final idTeks =
        await _pengaturanRepository.ambilNilai(AkunKonstanta.kunciSesiUserId);
    final id = int.tryParse(idTeks ?? '');
    if (id == null) return null;
    final pengguna = await _datasource.cariById(id);
    if (pengguna == null || !pengguna.aktif) return null;
    return pengguna;
  }

  /// Masuk dengan username + kata sandi. Melempar [AuthException]
  /// berpesan jelas bila gagal. Mengembalikan pengguna yang masuk
  /// dan menyimpan sesinya.
  Future<Pengguna> masuk(String username, String sandi) async {
    final nama = username.trim().toLowerCase();
    final pengguna = await _datasource.cariByUsername(nama);
    if (pengguna == null ||
        !pengguna.aktif ||
        pengguna.passwordHash != AkunKonstanta.hashSandi(sandi)) {
      throw const AuthException('Username atau kata sandi salah.');
    }
    await _pengaturanRepository.simpanNilai(
      AkunKonstanta.kunciSesiUserId,
      pengguna.id.toString(),
    );
    return pengguna;
  }

  /// Keluar: menghapus sesi tersimpan.
  Future<void> keluar() =>
      _pengaturanRepository.hapusNilai(AkunKonstanta.kunciSesiUserId);

  /// Mengganti kata sandi pengguna [userId] setelah memverifikasi
  /// kata sandi lamanya. Melempar [AuthException] bila gagal.
  Future<void> gantiSandi({
    required int userId,
    required String sandiLama,
    required String sandiBaru,
  }) async {
    final pengguna = await _datasource.cariById(userId);
    if (pengguna == null) {
      throw const AuthException('Pengguna tidak ditemukan.');
    }
    if (pengguna.passwordHash != AkunKonstanta.hashSandi(sandiLama)) {
      throw const AuthException('Kata sandi lama salah.');
    }
    if (sandiBaru.length < 6) {
      throw const AuthException('Kata sandi baru minimal 6 karakter.');
    }
    await _datasource.perbaruiHashSandi(
      userId,
      AkunKonstanta.hashSandi(sandiBaru),
    );
  }
}
