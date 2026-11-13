import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/database_service.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

sealed class DatabaseEvent extends Equatable {
  const DatabaseEvent();

  @override
  List<Object?> get props => [];
}

/// Mengekspor database aktif (.db) untuk dibagikan/disimpan.
class DatabaseEksporDiminta extends DatabaseEvent {
  const DatabaseEksporDiminta();
}

/// Mengekspor dump teks .sql dari database aktif.
class DatabaseEksporSqlDiminta extends DatabaseEvent {
  const DatabaseEksporSqlDiminta();
}

/// Mengimpor database dari berkas .db pilihan (menimpa semua data).
class DatabaseImporDiminta extends DatabaseEvent {
  const DatabaseImporDiminta(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum DatabaseStatus { awal, bekerja, eksporSiap, imporSelesai, gagal }

class DatabaseState extends Equatable {
  const DatabaseState({
    this.status = DatabaseStatus.awal,
    this.berkasHasil,
    this.pesan,
  });

  final DatabaseStatus status;

  /// Berkas hasil ekspor yang siap dibagikan.
  final File? berkasHasil;
  final String? pesan;

  DatabaseState copyWith({
    DatabaseStatus? status,
    File? berkasHasil,
    String? pesan,
  }) {
    return DatabaseState(
      status: status ?? this.status,
      berkasHasil: berkasHasil ?? this.berkasHasil,
      pesan: pesan ?? this.pesan,
    );
  }

  @override
  List<Object?> get props => [status, berkasHasil?.path, pesan];
}

// ---------------------------------------------------------------------------
// Bloc
// ---------------------------------------------------------------------------

class DatabaseBloc extends Bloc<DatabaseEvent, DatabaseState> {
  DatabaseBloc(this._service) : super(const DatabaseState()) {
    on<DatabaseEksporDiminta>(_onEkspor);
    on<DatabaseEksporSqlDiminta>(_onEksporSql);
    on<DatabaseImporDiminta>(_onImpor);
  }

  final DatabaseService _service;

  Future<void> _onEkspor(
    DatabaseEksporDiminta event,
    Emitter<DatabaseState> emit,
  ) async {
    emit(state.copyWith(status: DatabaseStatus.bekerja));
    try {
      final berkas = await _service.eksporDb();
      emit(state.copyWith(
        status: DatabaseStatus.eksporSiap,
        berkasHasil: berkas,
        pesan: 'Database diekspor: ${berkas.path}',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: DatabaseStatus.gagal,
        pesan: 'Gagal mengekspor database: $e',
      ));
    }
    emit(state.copyWith(status: DatabaseStatus.awal));
  }

  Future<void> _onEksporSql(
    DatabaseEksporSqlDiminta event,
    Emitter<DatabaseState> emit,
  ) async {
    emit(state.copyWith(status: DatabaseStatus.bekerja));
    try {
      final berkas = await _service.eksporSql();
      emit(state.copyWith(
        status: DatabaseStatus.eksporSiap,
        berkasHasil: berkas,
        pesan: 'Dump SQL diekspor: ${berkas.path}',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: DatabaseStatus.gagal,
        pesan: 'Gagal membuat dump SQL: $e',
      ));
    }
    emit(state.copyWith(status: DatabaseStatus.awal));
  }

  Future<void> _onImpor(
    DatabaseImporDiminta event,
    Emitter<DatabaseState> emit,
  ) async {
    // Impor database boleh dilakukan admin maupun superadmin; berkas
    // tetap divalidasi dan pengguna sudah mengonfirmasi dialog
    // peringatan menimpa data di halaman Pengaturan.
    emit(state.copyWith(status: DatabaseStatus.bekerja));
    // Validasi ikut dibungkus try: bila pemeriksaannya sendiri yang
    // gagal (berkas hilang di tengah jalan, IO error), status harus
    // kembali dengan pesan — bukan berhenti di status bekerja.
    final String? kesalahan;
    try {
      kesalahan = await _service.validasiImpor(event.path);
    } catch (e) {
      emit(state.copyWith(
        status: DatabaseStatus.gagal,
        pesan: 'Gagal memeriksa berkas impor: $e',
      ));
      emit(state.copyWith(status: DatabaseStatus.awal));
      return;
    }
    if (kesalahan != null) {
      emit(state.copyWith(status: DatabaseStatus.gagal, pesan: kesalahan));
      emit(state.copyWith(status: DatabaseStatus.awal));
      return;
    }
    try {
      await _service.imporDb(event.path);
      emit(state.copyWith(
        status: DatabaseStatus.imporSelesai,
        pesan: 'Database berhasil diimpor. Semua data diganti dari '
            'berkas cadangan.',
      ));
    } catch (e) {
      emit(state.copyWith(
        status: DatabaseStatus.gagal,
        pesan: 'Gagal mengimpor database: $e',
      ));
    }
    emit(state.copyWith(status: DatabaseStatus.awal));
  }
}
