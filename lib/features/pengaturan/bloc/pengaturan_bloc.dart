import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/pengaturan.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/pengaturan_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

sealed class PengaturanEvent extends Equatable {
  const PengaturanEvent();

  @override
  List<Object?> get props => [];
}

class PengaturanDimuat extends PengaturanEvent {
  const PengaturanDimuat();
}

/// Menyimpan baris kop surat saja (nama daerah & alamat kantor).
/// Khusus superadmin.
class KopDisimpan extends PengaturanEvent {
  const KopDisimpan({required this.namaDaerah, required this.alamatKantor});

  final String namaDaerah;
  final String alamatKantor;

  @override
  List<Object?> get props => [namaDaerah, alamatKantor];
}

/// Menyimpan blok penandatangan saja (nama, pangkat/NRP, jabatan,
/// baris a.n., kota). Boleh dilakukan admin maupun superadmin.
class PenandatanganDisimpan extends PengaturanEvent {
  const PenandatanganDisimpan({
    required this.namaPenandatangan,
    required this.pangkatNrp,
    required this.jabatan,
    required this.anBaris,
    required this.kota,
  });

  final String namaPenandatangan;
  final String pangkatNrp;
  final String jabatan;
  final String anBaris;
  final String kota;

  @override
  List<Object?> get props =>
      [namaPenandatangan, pangkatNrp, jabatan, anBaris, kota];
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum PengaturanStatus { awal, memuat, siap, menyimpan, tersimpan, gagal }

class PengaturanState extends Equatable {
  const PengaturanState({
    this.status = PengaturanStatus.awal,
    this.pengaturan = const Pengaturan(),
    this.pesanKesalahan,
  });

  final PengaturanStatus status;
  final Pengaturan pengaturan;
  final String? pesanKesalahan;

  PengaturanState copyWith({
    PengaturanStatus? status,
    Pengaturan? pengaturan,
    String? pesanKesalahan,
  }) {
    return PengaturanState(
      status: status ?? this.status,
      pengaturan: pengaturan ?? this.pengaturan,
      pesanKesalahan: pesanKesalahan ?? this.pesanKesalahan,
    );
  }

  @override
  List<Object?> get props => [status, pengaturan, pesanKesalahan];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class PengaturanBloc extends Bloc<PengaturanEvent, PengaturanState> {
  PengaturanBloc(this._repository, this._authRepository)
      : super(const PengaturanState()) {
    on<PengaturanDimuat>(_onDimuat);
    on<KopDisimpan>(_onKopDisimpan);
    on<PenandatanganDisimpan>(_onPenandatanganDisimpan);
  }

  final PengaturanRepository _repository;
  final AuthRepository _authRepository;

  Future<void> _onDimuat(
    PengaturanDimuat event,
    Emitter<PengaturanState> emit,
  ) async {
    emit(state.copyWith(status: PengaturanStatus.memuat));
    try {
      final pengaturan = await _repository.ambil();
      emit(state.copyWith(
        status: PengaturanStatus.siap,
        pengaturan: pengaturan,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: PengaturanStatus.gagal,
        pesanKesalahan: 'Gagal memuat pengaturan: $e',
      ));
    }
  }

  Future<void> _onKopDisimpan(
    KopDisimpan event,
    Emitter<PengaturanState> emit,
  ) async {
    try {
      // Pertahanan berlapis: kop surat hanya boleh diubah superadmin,
      // diperiksa lagi di lapisan ini (seksi kop sendiri tidak
      // dirender untuk admin di UI). Pemeriksaan sesi ikut di dalam
      // try agar kegagalannya pun jadi pesan, bukan exception diam.
      final sesi = await _authRepository.sesiSaatIni();
      if (sesi == null || !sesi.peran.adalahSuperadmin) {
        emit(state.copyWith(
          status: PengaturanStatus.gagal,
          pesanKesalahan: 'Hanya superadmin yang bisa mengubah kop surat.',
        ));
        return;
      }
      emit(state.copyWith(status: PengaturanStatus.menyimpan));
      await _repository.simpanKop(
        namaDaerah: event.namaDaerah,
        alamatKantor: event.alamatKantor,
      );
      emit(state.copyWith(
        status: PengaturanStatus.tersimpan,
        pengaturan: state.pengaturan.copyWith(
          namaDaerah: event.namaDaerah,
          alamatKantor: event.alamatKantor,
        ),
      ));
    } catch (e) {
      emit(state.copyWith(
        status: PengaturanStatus.gagal,
        pesanKesalahan: 'Gagal menyimpan kop surat: $e',
      ));
    }
  }

  Future<void> _onPenandatanganDisimpan(
    PenandatanganDisimpan event,
    Emitter<PengaturanState> emit,
  ) async {
    try {
      // Blok penandatangan boleh diubah admin maupun superadmin;
      // cukup ada sesi yang masuk. Pemeriksaan sesi ikut di dalam
      // try agar kegagalannya pun jadi pesan, bukan exception diam.
      final sesi = await _authRepository.sesiSaatIni();
      if (sesi == null) {
        emit(state.copyWith(
          status: PengaturanStatus.gagal,
          pesanKesalahan: 'Sesi login tidak ditemukan.',
        ));
        return;
      }
      emit(state.copyWith(status: PengaturanStatus.menyimpan));
      await _repository.simpanPenandatangan(
        namaPenandatangan: event.namaPenandatangan,
        pangkatNrp: event.pangkatNrp,
        jabatan: event.jabatan,
        anBaris: event.anBaris,
        kota: event.kota,
      );
      emit(state.copyWith(
        status: PengaturanStatus.tersimpan,
        pengaturan: state.pengaturan.copyWith(
          namaPenandatangan: event.namaPenandatangan,
          pangkatNrp: event.pangkatNrp,
          jabatan: event.jabatan,
          anBaris: event.anBaris,
          kota: event.kota,
        ),
      ));
    } catch (e) {
      emit(state.copyWith(
        status: PengaturanStatus.gagal,
        pesanKesalahan: 'Gagal menyimpan penandatangan: $e',
      ));
    }
  }
}
