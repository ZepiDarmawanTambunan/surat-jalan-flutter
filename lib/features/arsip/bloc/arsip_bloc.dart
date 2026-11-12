import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/surat.dart';
import '../../../data/repositories/surat_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

sealed class ArsipEvent extends Equatable {
  const ArsipEvent();

  @override
  List<Object?> get props => [];
}

class ArsipDimuat extends ArsipEvent {
  const ArsipDimuat();
}

class ArsipPencarianDiubah extends ArsipEvent {
  const ArsipPencarianDiubah(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class ArsipSuratDihapus extends ArsipEvent {
  const ArsipSuratDihapus(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

class ArsipSuratDiajukanUlang extends ArsipEvent {
  const ArsipSuratDiajukanUlang(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum ArsipStatus { awal, memuat, siap, gagal }

class ArsipState extends Equatable {
  const ArsipState({
    this.status = ArsipStatus.awal,
    this.semua = const [],
    this.query = '',
    this.suratHasilAjuan,
    this.pesanKesalahan,
  });

  final ArsipStatus status;

  /// Seluruh surat di arsip (terbaru dulu).
  final List<Surat> semua;
  final String query;

  /// Surat baru hasil "Ajukan Ulang" terakhir (untuk dibuka pratinjaunya).
  final Surat? suratHasilAjuan;
  final String? pesanKesalahan;

  /// Surat setelah disaring kata pencarian (semua kolom).
  List<Surat> get tersaring {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return semua;
    return semua.where((s) => s.teksPencarian.contains(q)).toList();
  }

  ArsipState copyWith({
    ArsipStatus? status,
    List<Surat>? semua,
    String? query,
    Surat? suratHasilAjuan,
    bool kosongkanHasilAjuan = false,
    String? pesanKesalahan,
  }) {
    return ArsipState(
      status: status ?? this.status,
      semua: semua ?? this.semua,
      query: query ?? this.query,
      suratHasilAjuan:
          kosongkanHasilAjuan ? null : (suratHasilAjuan ?? this.suratHasilAjuan),
      pesanKesalahan: pesanKesalahan ?? this.pesanKesalahan,
    );
  }

  @override
  List<Object?> get props =>
      [status, semua, query, suratHasilAjuan, pesanKesalahan];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class ArsipBloc extends Bloc<ArsipEvent, ArsipState> {
  ArsipBloc(this._repository) : super(const ArsipState()) {
    on<ArsipDimuat>(_onDimuat);
    on<ArsipPencarianDiubah>(_onPencarianDiubah);
    on<ArsipSuratDihapus>(_onDihapus);
    on<ArsipSuratDiajukanUlang>(_onDiajukanUlang);
  }

  final SuratRepository _repository;

  Future<void> _muatUlang(Emitter<ArsipState> emit) async {
    final semua = await _repository.semuaSurat();
    emit(state.copyWith(status: ArsipStatus.siap, semua: semua));
  }

  Future<void> _onDimuat(ArsipDimuat event, Emitter<ArsipState> emit) async {
    emit(state.copyWith(status: ArsipStatus.memuat));
    try {
      await _muatUlang(emit);
    } catch (e) {
      emit(state.copyWith(
        status: ArsipStatus.gagal,
        pesanKesalahan: 'Gagal memuat arsip: $e',
      ));
    }
  }

  void _onPencarianDiubah(
    ArsipPencarianDiubah event,
    Emitter<ArsipState> emit,
  ) {
    emit(state.copyWith(query: event.query));
  }

  Future<void> _onDihapus(
    ArsipSuratDihapus event,
    Emitter<ArsipState> emit,
  ) async {
    try {
      await _repository.hapusSurat(event.id);
      await _muatUlang(emit);
    } catch (e) {
      emit(state.copyWith(pesanKesalahan: 'Gagal menghapus surat: $e'));
    }
  }

  Future<void> _onDiajukanUlang(
    ArsipSuratDiajukanUlang event,
    Emitter<ArsipState> emit,
  ) async {
    try {
      final baru = await _repository.ajukanUlang(event.id);
      final semua = await _repository.semuaSurat();
      emit(state.copyWith(
        status: ArsipStatus.siap,
        semua: semua,
        suratHasilAjuan: baru,
      ));
      emit(state.copyWith(kosongkanHasilAjuan: true));
    } catch (e) {
      emit(state.copyWith(pesanKesalahan: 'Gagal mengajukan ulang: $e'));
    }
  }
}
