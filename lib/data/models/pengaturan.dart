import 'package:equatable/equatable.dart';

/// Pengaturan blok tanda tangan dokumen, tersimpan sebagai key-value
/// di tabel `pengaturan`.
class Pengaturan extends Equatable {
  const Pengaturan({
    this.namaDaerah = defaultNamaDaerah,
    this.alamatKantor = defaultAlamatKantor,
    this.namaPenandatangan = defaultNamaPenandatangan,
    this.pangkatNrp = defaultPangkatNrp,
    this.jabatan = defaultJabatan,
    this.anBaris = defaultAnBaris,
    this.kota = defaultKota,
  });

  static const String defaultNamaDaerah = 'SUMATERA UTARA';
  static const String defaultAlamatKantor = 'Jl. Putri Hijau No. 14 Medan 20111';
  static const String defaultNamaPenandatangan = 'MISRAYA BERNIYATI, S.E., S.I.K.';
  static const String defaultPangkatNrp = 'KOMPOL NRP 84061814';
  static const String defaultJabatan = 'KASUBDIT GAKKUM';
  static const String defaultAnBaris = 'a.n. DIREKTUR LALU LINTAS POLDA SUMUT';
  static const String defaultKota = 'Medan';

  static const String kunciNamaDaerah = 'nama_daerah';
  static const String kunciAlamatKantor = 'alamat_kantor';
  static const String kunciNamaPenandatangan = 'nama_penandatangan';
  static const String kunciPangkatNrp = 'pangkat_nrp';
  static const String kunciJabatan = 'jabatan';
  static const String kunciAnBaris = 'an_baris';
  static const String kunciKota = 'kota';

  /// Nama daerah untuk kop surat, dirender sebagai
  /// "DAERAH {namaDaerah}" — mis. "SUMATERA UTARA".
  final String namaDaerah;

  /// Baris alamat kantor di kop surat.
  final String alamatKantor;

  final String namaPenandatangan;
  final String pangkatNrp;
  final String jabatan;

  /// Baris di atas jabatan, mis. "a.n. DIREKTUR LALU LINTAS POLDA SUMUT".
  final String anBaris;

  /// Kota tempat surat dikeluarkan, mis. "Medan".
  final String kota;

  Pengaturan copyWith({
    String? namaDaerah,
    String? alamatKantor,
    String? namaPenandatangan,
    String? pangkatNrp,
    String? jabatan,
    String? anBaris,
    String? kota,
  }) {
    return Pengaturan(
      namaDaerah: namaDaerah ?? this.namaDaerah,
      alamatKantor: alamatKantor ?? this.alamatKantor,
      namaPenandatangan: namaPenandatangan ?? this.namaPenandatangan,
      pangkatNrp: pangkatNrp ?? this.pangkatNrp,
      jabatan: jabatan ?? this.jabatan,
      anBaris: anBaris ?? this.anBaris,
      kota: kota ?? this.kota,
    );
  }

  Map<String, String> toKeyValue() => {
        kunciNamaDaerah: namaDaerah,
        kunciAlamatKantor: alamatKantor,
        kunciNamaPenandatangan: namaPenandatangan,
        kunciPangkatNrp: pangkatNrp,
        kunciJabatan: jabatan,
        kunciAnBaris: anBaris,
        kunciKota: kota,
      };

  factory Pengaturan.fromKeyValue(Map<String, String> kv) => Pengaturan(
        namaDaerah: kv[kunciNamaDaerah] ?? defaultNamaDaerah,
        alamatKantor: kv[kunciAlamatKantor] ?? defaultAlamatKantor,
        namaPenandatangan:
            kv[kunciNamaPenandatangan] ?? defaultNamaPenandatangan,
        pangkatNrp: kv[kunciPangkatNrp] ?? defaultPangkatNrp,
        jabatan: kv[kunciJabatan] ?? defaultJabatan,
        anBaris: kv[kunciAnBaris] ?? defaultAnBaris,
        kota: kv[kunciKota] ?? defaultKota,
      );

  @override
  List<Object?> get props => [
        namaDaerah,
        alamatKantor,
        namaPenandatangan,
        pangkatNrp,
        jabatan,
        anBaris,
        kota,
      ];
}
