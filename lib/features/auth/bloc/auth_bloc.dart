import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/pengguna.dart';
import '../../../data/repositories/auth_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Memeriksa sesi tersimpan saat aplikasi dibuka.
class AuthSesiDiperiksa extends AuthEvent {
  const AuthSesiDiperiksa();
}

/// Mencoba masuk dengan username + kata sandi dari form login.
class AuthMasukDiminta extends AuthEvent {
  const AuthMasukDiminta(this.username, this.sandi);

  final String username;
  final String sandi;

  @override
  List<Object?> get props => [username];
}

/// Keluar dari sesi aktif.
class AuthKeluarDiminta extends AuthEvent {
  const AuthKeluarDiminta();
}

/// Mengganti kata sandi pengguna yang sedang masuk
/// (memverifikasi kata sandi lama terlebih dahulu).
class AuthSandiDiganti extends AuthEvent {
  const AuthSandiDiganti({required this.sandiLama, required this.sandiBaru});

  final String sandiLama;
  final String sandiBaru;

  @override
  List<Object?> get props => [];
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum AuthStatus {
  /// Sesi sedang diperiksa (layar pemuat).
  awal,

  /// Belum masuk: tampilkan layar login.
  belumMasuk,

  /// Sedang memproses login.
  memproses,

  /// Sudah masuk: [AuthState.pengguna] terisi.
  masuk,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.awal,
    this.pengguna,
    this.pesan,
  });

  final AuthStatus status;
  final Pengguna? pengguna;

  /// Pesan kesalahan login / hasil ganti sandi untuk ditampilkan.
  final String? pesan;

  bool get sudahMasuk => status == AuthStatus.masuk && pengguna != null;

  AuthState copyWith({
    AuthStatus? status,
    Pengguna? pengguna,
    String? pesan,
    bool hapusPengguna = false,
    bool hapusPesan = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      pengguna: hapusPengguna ? null : (pengguna ?? this.pengguna),
      pesan: hapusPesan ? null : (pesan ?? this.pesan),
    );
  }

  @override
  List<Object?> get props => [status, pengguna, pesan];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState()) {
    on<AuthSesiDiperiksa>(_onSesiDiperiksa);
    on<AuthMasukDiminta>(_onMasuk);
    on<AuthKeluarDiminta>(_onKeluar);
    on<AuthSandiDiganti>(_onSandiDiganti);
  }

  final AuthRepository _repository;

  Future<void> _onSesiDiperiksa(
    AuthSesiDiperiksa event,
    Emitter<AuthState> emit,
  ) async {
    // Wajib tahan error: bila database gagal dibuka (mis. berkas
    // rusak), aplikasi TIDAK boleh berhenti di layar pemuat
    // selamanya — jatuhkan ke layar login dengan pesan, agar
    // pengguna tahu ada masalah dan ada jalan keluar.
    try {
      final pengguna = await _repository.sesiSaatIni();
      if (pengguna == null) {
        emit(const AuthState(status: AuthStatus.belumMasuk));
      } else {
        emit(AuthState(status: AuthStatus.masuk, pengguna: pengguna));
      }
    } catch (e) {
      emit(AuthState(
        status: AuthStatus.belumMasuk,
        pesan: 'Gagal membuka data aplikasi: $e',
      ));
    }
  }

  Future<void> _onMasuk(
    AuthMasukDiminta event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.memproses, hapusPesan: true));
    try {
      final pengguna = await _repository.masuk(event.username, event.sandi);
      emit(AuthState(status: AuthStatus.masuk, pengguna: pengguna));
    } on AuthException catch (e) {
      emit(AuthState(status: AuthStatus.belumMasuk, pesan: e.pesan));
    } catch (e) {
      emit(AuthState(
        status: AuthStatus.belumMasuk,
        pesan: 'Gagal masuk: $e',
      ));
    }
  }

  Future<void> _onKeluar(
    AuthKeluarDiminta event,
    Emitter<AuthState> emit,
  ) async {
    // Apa pun yang terjadi saat menghapus sesi, pengguna harus
    // tetap keluar di tampilan — jangan sampai tombol Keluar terasa
    // tidak merespons hanya karena penyimpanan sesi gagal.
    try {
      await _repository.keluar();
    } catch (_) {
      // Diabaikan: status belumMasuk tetap dipancarkan di bawah.
    }
    emit(const AuthState(status: AuthStatus.belumMasuk));
  }

  Future<void> _onSandiDiganti(
    AuthSandiDiganti event,
    Emitter<AuthState> emit,
  ) async {
    final pengguna = state.pengguna;
    if (pengguna?.id == null) return;
    try {
      await _repository.gantiSandi(
        userId: pengguna!.id!,
        sandiLama: event.sandiLama,
        sandiBaru: event.sandiBaru,
      );
      emit(state.copyWith(pesan: 'Kata sandi berhasil diganti.'));
    } on AuthException catch (e) {
      emit(state.copyWith(pesan: e.pesan));
    } catch (e) {
      emit(state.copyWith(pesan: 'Gagal mengganti kata sandi: $e'));
    }
    // Pesan bersifat sesaat: tampilkan lewat listener lalu bersihkan.
    emit(state.copyWith(hapusPesan: true));
  }
}
