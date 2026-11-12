import 'package:equatable/equatable.dart';

import '../../core/utils/format_id.dart';

/// Varian dokumen: SJJ dengan barcode QR, SIJ tanpa barcode.
enum VarianSurat {
  sjj('SJJ'),
  sij('SIJ');

  const VarianSurat(this.kode);

  final String kode;

  bool get denganBarcode => this == VarianSurat.sjj;

  static VarianSurat dariKode(String kode) =>
      kode == 'SJJ' ? VarianSurat.sjj : VarianSurat.sij;
}

/// Mode penomoran surat: otomatis (nomor urut berjalan) atau manual
/// (nomor tampil diketik bebas, tidak memakan nomor urut).
enum ModeNomor {
  otomatis('otomatis'),
  manual('manual');

  const ModeNomor(this.kode);

  final String kode;

  static ModeNomor dariKode(String? kode) =>
      kode == 'manual' ? ModeNomor.manual : ModeNomor.otomatis;
}

/// Satu surat keterangan yang tersimpan di arsip.
class Surat extends Equatable {
  const Surat({
    this.id,
    required this.varian,
    required this.nomorUrut,
    this.modeNomor = ModeNomor.otomatis,
    this.nomorManual,
    required this.tanggalTerbit,
    required this.nama,
    this.pekerjaan = '',
    this.alamat = '',
    this.noKtp = '',
    this.nomorPolisi = '',
    this.merekKendaraan = '',
    this.jenisKendaraan = '',
    this.nomorRangka = '',
    this.nomorMesin = '',
    this.warna = '',
    this.atasNamaKendaraan = '',
    this.alamatKendaraan = '',
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final VarianSurat varian;

  /// Nomor urut berjalan per tahun terbit (0 untuk surat bernomor manual).
  final int nomorUrut;

  /// Mode penomoran surat ini.
  final ModeNomor modeNomor;

  /// Nomor tampil bebas untuk mode manual (dipakai apa adanya).
  final String? nomorManual;
  final DateTime tanggalTerbit;

  // Data pemohon.
  final String nama;
  final String pekerjaan;
  final String alamat;
  final String noKtp;

  // Data kendaraan (a–h).
  final String nomorPolisi;
  final String merekKendaraan;
  final String jenisKendaraan;
  final String nomorRangka;
  final String nomorMesin;
  final String warna;
  final String atasNamaKendaraan;
  final String alamatKendaraan;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Nomor surat tampil, mis. / 001 / XI / 2026 / LANTAS.
  /// Untuk mode manual, teks nomor yang diketik dipakai apa adanya.
  String get nomorTampil => modeNomor == ModeNomor.manual
      ? (nomorManual ?? '')
      : formatNomorSurat(
          nomorUrut: nomorUrut,
          tanggalTerbit: tanggalTerbit,
        );

  /// Semua teks yang bisa dicari dari layar Arsip.
  String get teksPencarian => [
        nomorTampil,
        varian.kode,
        nama,
        pekerjaan,
        alamat,
        noKtp,
        nomorPolisi,
        merekKendaraan,
        jenisKendaraan,
        nomorRangka,
        nomorMesin,
        warna,
        atasNamaKendaraan,
        alamatKendaraan,
        formatTanggalPanjang(tanggalTerbit),
      ].join(' ').toLowerCase();

  Surat copyWith({
    int? id,
    VarianSurat? varian,
    int? nomorUrut,
    ModeNomor? modeNomor,
    String? nomorManual,
    DateTime? tanggalTerbit,
    String? nama,
    String? pekerjaan,
    String? alamat,
    String? noKtp,
    String? nomorPolisi,
    String? merekKendaraan,
    String? jenisKendaraan,
    String? nomorRangka,
    String? nomorMesin,
    String? warna,
    String? atasNamaKendaraan,
    String? alamatKendaraan,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Surat(
      id: id ?? this.id,
      varian: varian ?? this.varian,
      nomorUrut: nomorUrut ?? this.nomorUrut,
      modeNomor: modeNomor ?? this.modeNomor,
      nomorManual: nomorManual ?? this.nomorManual,
      tanggalTerbit: tanggalTerbit ?? this.tanggalTerbit,
      nama: nama ?? this.nama,
      pekerjaan: pekerjaan ?? this.pekerjaan,
      alamat: alamat ?? this.alamat,
      noKtp: noKtp ?? this.noKtp,
      nomorPolisi: nomorPolisi ?? this.nomorPolisi,
      merekKendaraan: merekKendaraan ?? this.merekKendaraan,
      jenisKendaraan: jenisKendaraan ?? this.jenisKendaraan,
      nomorRangka: nomorRangka ?? this.nomorRangka,
      nomorMesin: nomorMesin ?? this.nomorMesin,
      warna: warna ?? this.warna,
      atasNamaKendaraan: atasNamaKendaraan ?? this.atasNamaKendaraan,
      alamatKendaraan: alamatKendaraan ?? this.alamatKendaraan,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'varian': varian.kode,
        'nomor_urut': nomorUrut,
        'mode_nomor': modeNomor.kode,
        'nomor_manual': nomorManual,
        'tanggal_terbit': tanggalTerbit.toIso8601String(),
        'nama': nama,
        'pekerjaan': pekerjaan,
        'alamat': alamat,
        'no_ktp': noKtp,
        'nomor_polisi': nomorPolisi,
        'merek_kendaraan': merekKendaraan,
        'jenis_kendaraan': jenisKendaraan,
        'nomor_rangka': nomorRangka,
        'nomor_mesin': nomorMesin,
        'warna': warna,
        'atas_nama_kendaraan': atasNamaKendaraan,
        'alamat_kendaraan': alamatKendaraan,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  factory Surat.fromMap(Map<String, Object?> map) => Surat(
        id: map['id'] as int?,
        varian: VarianSurat.dariKode(map['varian'] as String),
        nomorUrut: map['nomor_urut'] as int,
        modeNomor: ModeNomor.dariKode(map['mode_nomor'] as String?),
        nomorManual: map['nomor_manual'] as String?,
        tanggalTerbit: DateTime.parse(map['tanggal_terbit'] as String),
        nama: map['nama'] as String,
        pekerjaan: (map['pekerjaan'] as String?) ?? '',
        alamat: (map['alamat'] as String?) ?? '',
        noKtp: (map['no_ktp'] as String?) ?? '',
        nomorPolisi: (map['nomor_polisi'] as String?) ?? '',
        merekKendaraan: (map['merek_kendaraan'] as String?) ?? '',
        jenisKendaraan: (map['jenis_kendaraan'] as String?) ?? '',
        nomorRangka: (map['nomor_rangka'] as String?) ?? '',
        nomorMesin: (map['nomor_mesin'] as String?) ?? '',
        warna: (map['warna'] as String?) ?? '',
        atasNamaKendaraan: (map['atas_nama_kendaraan'] as String?) ?? '',
        alamatKendaraan: (map['alamat_kendaraan'] as String?) ?? '',
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
        updatedAt: map['updated_at'] == null
            ? null
            : DateTime.parse(map['updated_at'] as String),
      );

  @override
  List<Object?> get props => [
        id,
        varian,
        nomorUrut,
        modeNomor,
        nomorManual,
        tanggalTerbit,
        nama,
        pekerjaan,
        alamat,
        noKtp,
        nomorPolisi,
        merekKendaraan,
        jenisKendaraan,
        nomorRangka,
        nomorMesin,
        warna,
        atasNamaKendaraan,
        alamatKendaraan,
        createdAt,
        updatedAt,
      ];
}
