import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Jenis aset gambar dokumen yang bisa diganti dari Pengaturan.
enum JenisAset {
  logoPolri('aset_logo_polri', 'Logo Polri', 'assets/dokumen/logo_polri.png'),
  logoDitlantas(
    'aset_logo_ditlantas',
    'Logo Ditlantas',
    'assets/dokumen/logo_ditlantas.png',
  ),
  logoCap('aset_logo_cap', 'Logo Cap / Stempel', 'assets/dokumen/logo_cap.png'),
  ttd('aset_ttd', 'Tanda Tangan', 'assets/dokumen/ttd.png'),
  bgWatermark(
    'aset_bg_watermark',
    'Background Watermark',
    'assets/dokumen/bg_watermark.png',
  );

  const JenisAset(this.kunci, this.label, this.pathBawaan);

  /// Kunci di tabel `pengaturan` yang menyimpan path berkas unggahan.
  final String kunci;

  final String label;

  /// Path aset bawaan yang terbundel di aplikasi.
  final String pathBawaan;
}

/// Kumpulan byte gambar aset aktif (bawaan atau unggahan) untuk PDF.
class AsetDokumen extends Equatable {
  const AsetDokumen({
    this.logoPolri,
    this.logoDitlantas,
    this.logoCap,
    this.ttd,
    this.bgWatermark,
  });

  final Uint8List? logoPolri;
  final Uint8List? logoDitlantas;
  final Uint8List? logoCap;
  final Uint8List? ttd;
  final Uint8List? bgWatermark;

  Uint8List? untukJenis(JenisAset jenis) => switch (jenis) {
        JenisAset.logoPolri => logoPolri,
        JenisAset.logoDitlantas => logoDitlantas,
        JenisAset.logoCap => logoCap,
        JenisAset.ttd => ttd,
        JenisAset.bgWatermark => bgWatermark,
      };

  @override
  List<Object?> get props => [
        logoPolri?.length,
        logoDitlantas?.length,
        logoCap?.length,
        ttd?.length,
        bgWatermark?.length,
      ];
}
