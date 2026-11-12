import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';

/// Peran pengguna aplikasi.
///
/// - [superadmin]: semua menu dan semua seksi Pengaturan (kop surat,
///   penandatangan, 5 aset dokumen, database).
/// - [admin]: semua menu juga, tetapi di Pengaturan hanya melihat
///   seksi Penandatangan, Aset Tanda Tangan (aset TTD), dan Database
///   (termasuk impor). Seksi lain tidak dirender untuk admin.
enum PeranPengguna {
  superadmin('superadmin', 'Superadmin'),
  admin('admin', 'Admin');

  const PeranPengguna(this.kode, this.label);

  final String kode;
  final String label;

  bool get adalahSuperadmin => this == PeranPengguna.superadmin;

  static PeranPengguna dariKode(String? kode) =>
      kode == 'admin' ? PeranPengguna.admin : PeranPengguna.superadmin;
}

/// Akun pengguna lokal (tabel `users`). Login memakai username +
/// kata sandi; sandi hanya disimpan sebagai hash SHA-256.
class Pengguna extends Equatable {
  const Pengguna({
    this.id,
    required this.username,
    required this.passwordHash,
    required this.peran,
    required this.namaTampil,
    this.aktif = true,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String username;

  /// Hash SHA-256 hex dari kata sandi (tidak pernah teks biasa).
  final String passwordHash;
  final PeranPengguna peran;
  final String namaTampil;
  final bool aktif;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Pengguna copyWith({
    int? id,
    String? username,
    String? passwordHash,
    PeranPengguna? peran,
    String? namaTampil,
    bool? aktif,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Pengguna(
      id: id ?? this.id,
      username: username ?? this.username,
      passwordHash: passwordHash ?? this.passwordHash,
      peran: peran ?? this.peran,
      namaTampil: namaTampil ?? this.namaTampil,
      aktif: aktif ?? this.aktif,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'username': username,
        'password_hash': passwordHash,
        'role': peran.kode,
        'nama_tampil': namaTampil,
        'aktif': aktif ? 1 : 0,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  factory Pengguna.fromMap(Map<String, Object?> map) => Pengguna(
        id: map['id'] as int?,
        username: map['username'] as String,
        passwordHash: map['password_hash'] as String,
        peran: PeranPengguna.dariKode(map['role'] as String?),
        namaTampil: map['nama_tampil'] as String? ?? '',
        aktif: (map['aktif'] as int? ?? 1) == 1,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
        updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? ''),
      );

  @override
  List<Object?> get props => [
        id,
        username,
        passwordHash,
        peran,
        namaTampil,
        aktif,
        createdAt,
        updatedAt,
      ];
}

/// Akun dummy bawaan yang dibuat (seed) saat database pertama dibuat,
/// plus kunci sesi & fungsi hash kata sandi.
class AkunKonstanta {
  static const String usernameSuperadmin = 'superadmin';
  static const String sandiSuperadmin = 'superadmin123';
  static const String namaSuperadmin = 'Superadmin';

  static const String usernameAdmin = 'admin';
  static const String sandiAdmin = 'admin123';
  static const String namaAdmin = 'Admin';

  /// Kunci di tabel `pengaturan` yang menyimpan id pengguna yang
  /// sedang masuk (sesi login lokal).
  static const String kunciSesiUserId = 'sesi_user_id';

  /// Hash SHA-256 hex dari kata sandi.
  static String hashSandi(String sandi) =>
      sha256.convert(utf8.encode(sandi)).toString();
}
