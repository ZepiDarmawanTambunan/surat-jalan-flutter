import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/aset_dokumen.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/aset_service.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

sealed class AsetEvent extends Equatable {
  const AsetEvent();

  @override
  List<Object?> get props => [];
}

class AsetDimuat extends AsetEvent {
  const AsetDimuat();
}

/// Mengganti satu aset dengan berkas gambar unggahan.
class AsetDiganti extends AsetEvent {
  const AsetDiganti(this.jenis, this.pathSumber);

  final JenisAset jenis;
  final String pathSumber;

  @override
  List<Object?> get props => [jenis, pathSumber];
}

/// Mengembalikan satu aset ke gambar bawaan.
class AsetDikembalikan extends AsetEvent {
  const AsetDikembalikan(this.jenis);

  final JenisAset jenis;

  @override
  List<Object?> get props => [jenis];
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum AsetStatus { awal, memuat, siap, gagal }

class AsetState extends Equatable {
  const AsetState({
    this.status = AsetStatus.awal,
    this.aset = const AsetDokumen(),
    this.pathUnggahan = const {},
    this.pesan,
  });

  final AsetStatus status;

  /// Byte aset aktif untuk pratinjau & PDF.
  final AsetDokumen aset;

  /// Path berkas unggahan per jenis (tidak ada entri = masih bawaan).
  final Map<JenisAset, String?> pathUnggahan;
  final String? pesan;

  bool memakaiUnggahan(JenisAset jenis) => pathUnggahan[jenis] != null;

  AsetState copyWith({
    AsetStatus? status,
    AsetDokumen? aset,
    Map<JenisAset, String?>? pathUnggahan,
    String? pesan,
  }) {
    return AsetState(
      status: status ?? this.status,
      aset: aset ?? this.aset,
      pathUnggahan: pathUnggahan ?? this.pathUnggahan,
      pesan: pesan ?? this.pesan,
    );
  }

  @override
  List<Object?> get props => [status, aset, pathUnggahan, pesan];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class AsetBloc extends Bloc<AsetEvent, AsetState> {
  AsetBloc(this._service, this._authRepository) : super(const AsetState()) {
    on<AsetDimuat>(_onDimuat);
    on<AsetDiganti>(_onDiganti);
    on<AsetDikembalikan>(_onDikembalikan);
  }

  final AsetService _service;
  final AuthRepository _authRepository;

  /// Aset tanda tangan boleh diganti kedua peran; aset lain khusus
  /// superadmin. Mengembalikan pesan penolakan, atau null bila boleh.
  Future<String?> _cekIzinUbah(JenisAset jenis) async {
    if (jenis == JenisAset.ttd) return null;
    final sesi = await _authRepository.sesiSaatIni();
    if (sesi != null && sesi.peran.adalahSuperadmin) return null;
    return 'Hanya superadmin yang bisa mengganti ${jenis.label}.';
  }

  Future<void> _muatUlang(Emitter<AsetState> emit, {String? pesan}) async {
    final aset = await _service.muatAktif(paksaMuatUlang: true);
    final paths = await _service.semuaPathUnggahan();
    emit(state.copyWith(
      status: AsetStatus.siap,
      aset: aset,
      pathUnggahan: paths,
      pesan: pesan,
    ));
  }

  Future<void> _onDimuat(AsetDimuat event, Emitter<AsetState> emit) async {
    emit(state.copyWith(status: AsetStatus.memuat));
    try {
      await _muatUlang(emit);
    } catch (e) {
      emit(state.copyWith(
        status: AsetStatus.gagal,
        pesan: 'Gagal memuat aset: $e',
      ));
    }
  }

  Future<void> _onDiganti(AsetDiganti event, Emitter<AsetState> emit) async {
    // Seluruh handler dibungkus try/catch: kegagalan IO saat
    // menyalin berkas / memuat ulang harus jadi pesan ke pengguna,
    // bukan exception yang hilang tanpa umpan balik.
    try {
      final ditolak = await _cekIzinUbah(event.jenis);
      if (ditolak != null) {
        emit(state.copyWith(status: AsetStatus.gagal, pesan: ditolak));
        emit(state.copyWith(status: AsetStatus.siap));
        return;
      }
      final kesalahan = await _service.simpanUnggahan(
        event.jenis,
        event.pathSumber,
      );
      if (kesalahan != null) {
        emit(state.copyWith(status: AsetStatus.gagal, pesan: kesalahan));
        emit(state.copyWith(status: AsetStatus.siap));
        return;
      }
      await _muatUlang(emit, pesan: '${event.jenis.label} berhasil diganti.');
    } catch (e) {
      emit(state.copyWith(
        status: AsetStatus.gagal,
        pesan: 'Gagal mengganti ${event.jenis.label}: $e',
      ));
      emit(state.copyWith(status: AsetStatus.siap));
    }
  }

  Future<void> _onDikembalikan(
    AsetDikembalikan event,
    Emitter<AsetState> emit,
  ) async {
    try {
      final ditolak = await _cekIzinUbah(event.jenis);
      if (ditolak != null) {
        emit(state.copyWith(status: AsetStatus.gagal, pesan: ditolak));
        emit(state.copyWith(status: AsetStatus.siap));
        return;
      }
      await _service.kembalikanBawaan(event.jenis);
      await _muatUlang(
        emit,
        pesan: '${event.jenis.label} dikembalikan ke bawaan.',
      );
    } catch (e) {
      emit(state.copyWith(
        status: AsetStatus.gagal,
        pesan: 'Gagal mengembalikan ${event.jenis.label}: $e',
      ));
      emit(state.copyWith(status: AsetStatus.siap));
    }
  }
}
