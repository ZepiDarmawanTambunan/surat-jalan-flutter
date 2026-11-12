import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/format_id.dart';
import '../../../data/models/surat.dart';
import '../../../data/repositories/surat_repository.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

sealed class BuatSuratEvent extends Equatable {
  const BuatSuratEvent();

  @override
  List<Object?> get props => [];
}

/// Memuat nomor berikutnya & tanggal hari ini untuk ditampilkan di formulir.
class BuatSuratDimuat extends BuatSuratEvent {
  const BuatSuratDimuat();
}

/// Mengirim isian formulir untuk dibuatkan surat.
class BuatSuratDikirim extends BuatSuratEvent {
  const BuatSuratDikirim(this.draft);

  final SuratDraft draft;

  @override
  List<Object?> get props => [draft.varian, draft.nama];
}

/// Mengosongkan status tersimpan setelah pratinjau ditutup.
class BuatSuratDireset extends BuatSuratEvent {
  const BuatSuratDireset();
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum BuatSuratStatus { awal, memuat, siap, menyimpan, tersimpan, gagal }

class BuatSuratState extends Equatable {
  const BuatSuratState({
    this.status = BuatSuratStatus.awal,
    this.nomorBerikutnya = 1,
    this.tanggalHariIni,
    this.suratTersimpan,
    this.pesanKesalahan,
  });

  final BuatSuratStatus status;
  final int nomorBerikutnya;
  final DateTime? tanggalHariIni;
  final Surat? suratTersimpan;
  final String? pesanKesalahan;

  /// Perkiraan nomor tampil surat berikutnya.
  String get nomorBerikutnyaTampil {
    final tanggal = tanggalHariIni ?? WaktuJakarta.now();
    return formatNomorSurat(nomorUrut: nomorBerikutnya, tanggalTerbit: tanggal);
  }

  BuatSuratState copyWith({
    BuatSuratStatus? status,
    int? nomorBerikutnya,
    DateTime? tanggalHariIni,
    Surat? suratTersimpan,
    String? pesanKesalahan,
  }) {
    return BuatSuratState(
      status: status ?? this.status,
      nomorBerikutnya: nomorBerikutnya ?? this.nomorBerikutnya,
      tanggalHariIni: tanggalHariIni ?? this.tanggalHariIni,
      suratTersimpan: suratTersimpan ?? this.suratTersimpan,
      pesanKesalahan: pesanKesalahan ?? this.pesanKesalahan,
    );
  }

  @override
  List<Object?> get props =>
      [status, nomorBerikutnya, tanggalHariIni, suratTersimpan, pesanKesalahan];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class BuatSuratBloc extends Bloc<BuatSuratEvent, BuatSuratState> {
  BuatSuratBloc(this._repository) : super(const BuatSuratState()) {
    on<BuatSuratDimuat>(_onDimuat);
    on<BuatSuratDikirim>(_onDikirim);
    on<BuatSuratDireset>(_onDireset);
  }

  final SuratRepository _repository;

  Future<void> _onDimuat(
    BuatSuratDimuat event,
    Emitter<BuatSuratState> emit,
  ) async {
    emit(state.copyWith(status: BuatSuratStatus.memuat));
    try {
      final sekarang = WaktuJakarta.now();
      final nomor = await _repository.nomorBerikutnya(sekarang.year);
      emit(state.copyWith(
        status: BuatSuratStatus.siap,
        nomorBerikutnya: nomor,
        tanggalHariIni: sekarang,
        pesanKesalahan: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuatSuratStatus.gagal,
        pesanKesalahan: 'Gagal memuat nomor surat: $e',
      ));
    }
  }

  Future<void> _onDikirim(
    BuatSuratDikirim event,
    Emitter<BuatSuratState> emit,
  ) async {
    emit(state.copyWith(status: BuatSuratStatus.menyimpan));
    try {
      final surat = await _repository.buatSurat(event.draft);
      // Muat ulang nomor berikutnya dari repository: surat bernomor
      // manual tidak memakan nomor urut otomatis.
      final berikut = await _repository.nomorBerikutnya(
        WaktuJakarta.now().year,
      );
      emit(state.copyWith(
        status: BuatSuratStatus.tersimpan,
        suratTersimpan: surat,
        nomorBerikutnya: berikut,
        pesanKesalahan: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BuatSuratStatus.gagal,
        pesanKesalahan: 'Gagal membuat surat: $e',
      ));
    }
  }

  void _onDireset(BuatSuratDireset event, Emitter<BuatSuratState> emit) {
    emit(state.copyWith(status: BuatSuratStatus.siap, suratTersimpan: null));
  }
}
