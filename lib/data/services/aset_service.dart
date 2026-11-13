import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/aset_dokumen.dart';
import '../repositories/pengaturan_repository.dart';

/// Service aset gambar dokumen (logo, cap, tanda tangan, watermark).
///
/// Setiap jenis aset punya gambar bawaan yang terbundel di aplikasi.
/// Pengguna bisa menggantinya dengan unggahan sendiri (aset tanda
/// tangan boleh kedua peran; aset lain khusus superadmin — dijaga di
/// AsetBloc): berkas disalin ke direktori dokumen aplikasi dan path-nya
/// disimpan di tabel `pengaturan`. PDF selalu memakai aset aktif
/// (unggahan bila ada).
class AsetService {
  AsetService(this._pengaturanRepository);

  final PengaturanRepository _pengaturanRepository;

  AsetDokumen? _cache;

  /// Memeriksa magic bytes berkas gambar (PNG/JPEG/WebP/GIF/BMP).
  static bool berkasGambarValid(List<int> bytes) {
    if (bytes.length < 12) return false;
    bool cocok(List<int> pola, [int offset = 0]) {
      for (var i = 0; i < pola.length; i++) {
        if (bytes[offset + i] != pola[i]) return false;
      }
      return true;
    }

    return cocok([0x89, 0x50, 0x4E, 0x47]) || // PNG
        cocok([0xFF, 0xD8, 0xFF]) || // JPEG
        cocok([0x47, 0x49, 0x46]) || // GIF
        cocok([0x42, 0x4D]) || // BMP
        (cocok([0x52, 0x49, 0x46, 0x46]) &&
            cocok([0x57, 0x45, 0x42, 0x50], 8)); // WebP (RIFF....WEBP)
  }

  /// Memeriksa gambar bisa DIDEKODE utuh, bukan hanya header-nya.
  /// Pemeriksaan magic bytes saja tidak cukup: berkas terpotong /
  /// rusak di tengah lolos header, lalu meledakkan pembuatan PDF
  /// ("Unable decode the image") untuk SEMUA surat. Dipakai saat
  /// menyimpan unggahan dan saat memuat aset aktif.
  static Future<bool> gambarBisaDidekode(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      codec.dispose();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Directory> _folderAset() async {
    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(docs.path, 'aset_dokumen'));
    await folder.create(recursive: true);
    return folder;
  }

  /// Path unggahan tersimpan untuk satu jenis aset (null bila bawaan).
  Future<String?> pathUnggahan(JenisAset jenis) =>
      _pengaturanRepository.ambilNilai(jenis.kunci);

  Future<Map<JenisAset, String?>> semuaPathUnggahan() async => {
        for (final jenis in JenisAset.values) jenis: await pathUnggahan(jenis),
      };

  /// Memuat byte semua aset aktif (unggahan bila ada, selain itu bawaan).
  Future<AsetDokumen> muatAktif({bool paksaMuatUlang = false}) async {
    if (_cache != null && !paksaMuatUlang) return _cache!;
    Future<Uint8List?> muatSatu(JenisAset jenis) async {
      final path = await pathUnggahan(jenis);
      if (path != null) {
        final berkas = File(path);
        if (await berkas.exists()) {
          final bytes = await berkas.readAsBytes();
          // Pertahanan berlapis: unggahan yang ternyata rusak
          // (mis. tersimpan dari versi aplikasi lama yang hanya
          // memeriksa header) JANGAN sampai masuk ke PDF — pakai
          // gambar bawaan untuk jenis ini.
          if (await gambarBisaDidekode(bytes)) return bytes;
        }
      }
      try {
        final data = await rootBundle.load(jenis.pathBawaan);
        return data.buffer.asUint8List();
      } catch (_) {
        return null;
      }
    }

    _cache = AsetDokumen(
      logoPolri: await muatSatu(JenisAset.logoPolri),
      logoDitlantas: await muatSatu(JenisAset.logoDitlantas),
      logoCap: await muatSatu(JenisAset.logoCap),
      ttd: await muatSatu(JenisAset.ttd),
      bgWatermark: await muatSatu(JenisAset.bgWatermark),
      logoQr: await muatSatu(JenisAset.logoQr),
    );
    return _cache!;
  }

  /// Meratakan gambar yang polanya tersimpan pada kanal alpha
  /// (transparan) ke latar putih, dan mengembalikannya sebagai PNG
  /// tanpa alpha — persis seperti gambar itu tampil di atas kertas.
  /// Mengembalikan byte asli bila perataan gagal.
  static Future<Uint8List> ratakanDiAtasPutih(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final sumber = frame.image;
      codec.dispose();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          0,
          0,
          sumber.width.toDouble(),
          sumber.height.toDouble(),
        ),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      canvas.drawImage(sumber, ui.Offset.zero, ui.Paint());
      final gambar = await recorder
          .endRecording()
          .toImage(sumber.width, sumber.height);
      sumber.dispose();
      final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
      gambar.dispose();
      if (data == null) return bytes;
      return data.buffer.asUint8List();
    } catch (_) {
      return bytes;
    }
  }

  /// Menyimpan berkas unggahan sebagai aset aktif untuk [jenis].
  ///
  /// Mengembalikan pesan kesalahan, atau null bila berhasil.
  Future<String?> simpanUnggahan(JenisAset jenis, String pathSumber) async {
    final sumber = File(pathSumber);
    if (!await sumber.exists()) {
      return 'Berkas tidak ditemukan.';
    }
    final bytes = await sumber.readAsBytes();
    if (!berkasGambarValid(bytes)) {
      return 'Berkas bukan gambar yang didukung (PNG/JPG/WebP/GIF/BMP).';
    }
    if (!await gambarBisaDidekode(bytes)) {
      return 'Berkas gambar rusak / tidak bisa dibaca utuh. '
          'Pilih berkas gambar lain.';
    }
    var bytesAkhir = bytes;
    var ekstensi = p.extension(pathSumber).toLowerCase();
    if (ekstensi.isEmpty || ekstensi.length > 5) ekstensi = '.png';
    if (jenis == JenisAset.bgWatermark) {
      // Watermark diratakan ke putih saat disimpan: gambar yang
      // polanya tersimpan pada kanal alpha rendah (seperti berkas
      // asli dari DOCX) tidak tampil di sebagian penampil PDF
      // (pratinjau aplikasi) walau muncul di berkas & hasil cetak.
      // Setelah rata menjadi PNG tanpa alpha, tampil di mana pun.
      // (Aset bawaan pun sudah diratakan dengan cara yang sama.)
      bytesAkhir = await ratakanDiAtasPutih(bytes);
      ekstensi = '.png';
    }
    final folder = await _folderAset();
    // Nama tetap per jenis agar unggahan baru menimpa yang lama.
    final tujuan = File(p.join(folder.path, '${jenis.name}$ekstensi'));
    final lama = await pathUnggahan(jenis);
    await tujuan.writeAsBytes(bytesAkhir, flush: true);
    if (lama != null && lama != tujuan.path) {
      final berkasLama = File(lama);
      if (await berkasLama.exists()) await berkasLama.delete();
    }
    await _pengaturanRepository.simpanNilai(jenis.kunci, tujuan.path);
    _cache = null;
    return null;
  }

  /// Mengembalikan satu jenis aset ke gambar bawaan aplikasi.
  Future<void> kembalikanBawaan(JenisAset jenis) async {
    final lama = await pathUnggahan(jenis);
    if (lama != null) {
      final berkas = File(lama);
      if (await berkas.exists()) await berkas.delete();
    }
    await _pengaturanRepository.hapusNilai(jenis.kunci);
    _cache = null;
  }

  /// Buang cache (mis. setelah impor database mengganti pengaturan).
  void segarkan() => _cache = null;
}
