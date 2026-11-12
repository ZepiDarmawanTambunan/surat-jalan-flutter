import 'package:flutter/material.dart';

import '../data/models/pengguna.dart';

/// Menu utama aplikasi.
///
/// Kedua peran melihat keempat menu yang sama (Beranda, Buat Surat,
/// Arsip, Pengaturan). Perbedaan peran ada pada ISI halaman Pengaturan:
/// admin hanya melihat seksi Penandatangan, Aset Tanda Tangan, dan
/// Database; superadmin melihat semua seksi (lihat PengaturanPage).
enum MenuAplikasi {
  beranda(Icons.home_outlined, Icons.home, 'Beranda'),
  buatSurat(Icons.note_add_outlined, Icons.note_add, 'Buat Surat'),
  arsip(Icons.folder_outlined, Icons.folder, 'Arsip'),
  pengaturan(Icons.settings_outlined, Icons.settings, 'Pengaturan');

  const MenuAplikasi(this.ikon, this.ikonAktif, this.label);

  final IconData ikon;
  final IconData ikonAktif;
  final String label;

  /// Daftar menu yang tampil untuk [peran], berurutan.
  ///
  /// Admin maupun superadmin mendapat semua menu; pembatasan admin
  /// berlaku pada seksi-seksi di dalam halaman Pengaturan.
  static List<MenuAplikasi> daftarUntuk(PeranPengguna peran) =>
      MenuAplikasi.values;
}
