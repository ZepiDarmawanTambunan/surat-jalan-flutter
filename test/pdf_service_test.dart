import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:surat_jalan/data/models/aset_dokumen.dart';
import 'package:surat_jalan/data/models/pengaturan.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/services/pdf_service.dart';

void main() {
  final service = PdfService();

  Surat contoh(VarianSurat varian) => Surat(
        id: 1,
        varian: varian,
        nomorUrut: 1,
        tanggalTerbit: DateTime(2026, 11, 12),
        nama: 'BUDI SANTOSO',
        pekerjaan: 'KARYAWAN SWASTA',
        alamat: 'Jl. Mangga Besar No. 10, Medan',
        noKtp: '1271010101900001',
        nomorPolisi: 'BK 1234 YQ',
        merekKendaraan: 'TOYOTA / AVANZA 1.3 E M/T',
        jenisKendaraan: 'MOBIL PENUMPANG',
        nomorRangka: 'MHKM5EA2JFJ004097',
        nomorMesin: '1NRF041107',
        warna: 'SILVER METALIK',
        atasNamaKendaraan: 'BUDI SANTOSO',
        alamatKendaraan: 'Jl. Mangga Besar No. 10, Medan',
      );

  /// Dokumen harus tepat satu halaman A4 (penanda /Count pada PDF).
  void expectSatuHalaman(List<int> bytes) {
    final teks = latin1.decode(bytes, allowInvalid: true);
    expect(teks, contains('/Count 1'));
    expect(teks, isNot(contains('/Count 2')));
  }

  test('PDF SJJ (dengan barcode) terbuat, satu berkas PDF valid', () async {
    final bytes = await service.buatPdf(contoh(VarianSurat.sjj), const Pengaturan());
    expect(bytes.length, greaterThan(3000));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expectSatuHalaman(bytes);
  });

  test('PDF SIJ (tanpa barcode) terbuat', () async {
    final bytes = await service.buatPdf(contoh(VarianSurat.sij), const Pengaturan());
    expect(bytes.length, greaterThan(3000));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('nama berkas mengikuti nomor surat', () {
    expect(
      service.namaBerkas(contoh(VarianSurat.sjj)),
      'surat-keterangan-001-xi-2026.pdf',
    );
  });

  test('nama berkas surat manual dibersihkan dari karakter khusus', () {
    final manual = contoh(VarianSurat.sij).copyWith(
      modeNomor: ModeNomor.manual,
      nomorManual: '/ 1025 / XI / 2026 / LANTAS',
    );
    expect(
      service.namaBerkas(manual),
      'surat-keterangan-1025-xi-2026-lantas.pdf',
    );
  });

  test('PDF dengan aset asli (logo, cap, ttd, bg) terbuat & valid', () async {
    Future<dynamic> baca(String nama) =>
        File('assets/dokumen/$nama').readAsBytes();
    final aset = AsetDokumen(
      logoPolri: await baca('logo_polri.png'),
      logoDitlantas: await baca('logo_ditlantas.png'),
      logoCap: await baca('logo_cap.png'),
      ttd: await baca('ttd.png'),
      bgWatermark: await baca('bg_watermark.png'),
      logoQr: await baca('logo_qr.png'),
    );

    final sjj = await service.buatPdf(
      contoh(VarianSurat.sjj),
      const Pengaturan(),
      aset: aset,
    );
    expect(ascii.decode(sjj.sublist(0, 5)), '%PDF-');
    expectSatuHalaman(sjj);
    // Jauh lebih besar dari PDF tanpa gambar karena memuat aset asli.
    expect(sjj.length, greaterThan(60000));

    final sij = await service.buatPdf(
      contoh(VarianSurat.sij),
      const Pengaturan(),
      aset: aset,
    );
    expect(ascii.decode(sij.sublist(0, 5)), '%PDF-');

    // Salin contoh untuk pemeriksaan visual di luar test.
    await File('/tmp/contoh_sjj.pdf').writeAsBytes(sjj);
    await File('/tmp/contoh_sij.pdf').writeAsBytes(sij);
  });

  group('baris kop surat & kop custom', () {
    test('baris kop bawaan: REPUBLIK (bukan REPUBUK), daerah & alamat '
        'bawaan', () {
      final baris = PdfService.barisKop(const Pengaturan());
      expect(baris[0], 'KEPOLISIAN NEGARA REPUBLIK INDONESIA');
      expect(baris[0], isNot(contains('REPUBUK')));
      expect(baris[1], 'DAERAH SUMATERA UTARA');
      expect(baris[2], 'DIREKTORAT LALU LINTAS');
      expect(baris[3], 'Jl. Putri Hijau No. 14 Medan 20111');
    });

    test('daerah & alamat kantor custom tampil di baris kop', () {
      const pengaturan = Pengaturan(
        namaDaerah: 'Jawa Barat',
        alamatKantor: 'Jl. Soekarno Hatta No. 748 Bandung 40286',
      );
      final baris = PdfService.barisKop(pengaturan);
      expect(baris[1], 'DAERAH JAWA BARAT');
      expect(baris[3], 'Jl. Soekarno Hatta No. 748 Bandung 40286');
    });

    test('PDF dengan pengaturan kop custom tetap valid', () async {
      const pengaturan = Pengaturan(
        namaDaerah: 'Jawa Barat',
        alamatKantor: 'Jl. Soekarno Hatta No. 748 Bandung 40286',
      );
      final bytes = await service.buatPdf(
        contoh(VarianSurat.sjj),
        pengaturan,
      );
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      await File('/tmp/contoh_kop_custom.pdf').writeAsBytes(bytes);
    });
  });

  test('PDF SJJ dengan logo Ditlantas di tengah QR tetap valid', () async {
    Future<dynamic> baca(String nama) =>
        File('assets/dokumen/$nama').readAsBytes();
    final aset = AsetDokumen(
      logoPolri: await baca('logo_polri.png'),
      logoDitlantas: await baca('logo_ditlantas.png'),
      logoCap: await baca('logo_cap.png'),
      ttd: await baca('ttd.png'),
      bgWatermark: await baca('bg_watermark.png'),
      logoQr: await baca('logo_qr.png'),
    );
    final bytes = await service.buatPdf(
      contoh(VarianSurat.sjj),
      const Pengaturan(),
      aset: aset,
    );
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(bytes.length, greaterThan(60000));
    await File('/tmp/contoh_sjj_qr_logo.pdf').writeAsBytes(bytes);
  });

  test('SJJ dengan muatan QR terbesar yang diizinkan tetap terbuat '
      '(nama 150 + nomor manual 150 + nopol 30)', () async {
    // Batas-batas BatasIsian menjaga muatan QR selalu di bawah
    // kapasitas kode QR level koreksi tinggi — regresi audit
    // ronde 2 (nama ±2000 karakter melempar InputTooLongException).
    final surat = Surat(
      varian: VarianSurat.sjj,
      nomorUrut: 0,
      modeNomor: ModeNomor.manual,
      nomorManual: 'M' * 150,
      tanggalTerbit: DateTime(2026, 11, 12),
      nama: 'N' * 150,
      nomorPolisi: 'P' * 30,
    );
    final bytes = await service.buatPdf(surat, const Pengaturan());
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expectSatuHalaman(bytes);
  });

  // Geometri mengikuti berkas DOCX asli surat ini (extent gambar
  // di document.xml, terverifikasi dari render dokumen aslinya):
  // kotak QR 68,2 pt di kanan atas kop dengan quiet zone; garis
  // kop 224,4 pt berakhir sebelum logo Polri; cap 140,9 pt di
  // belakang teks; ttd menumpang sisi kanan cap di lapisan depan.
  // PDF SJJ harus tetap tepat satu halaman.
  test('geometri DOCX: QR, garis kop, logo, cap & ttd konsisten, '
      'SJJ tetap satu halaman', () async {
    expect(PdfService.bantalanQr, greaterThan(0));
    expect(
      PdfService.ukuranKotakQr,
      PdfService.ukuranQr + PdfService.bantalanQr * 2,
    );
    expect(PdfService.ukuranKotakQr, greaterThan(PdfService.ukuranQr));
    // Logo tengah barcode mengikuti QR asli DOCX (petak aset
    // 108x98 px pada posisi (50, 53) px dari gambar 208x208 px
    // yang tampil 68,2 pt): seluruh petaknya di dalam kotak QR
    // dan luasnya di bawah sepertiga luas QR.
    expect(PdfService.logoQrLebar, greaterThan(0));
    expect(
      PdfService.logoQrKiri + PdfService.logoQrLebar,
      lessThan(PdfService.ukuranKotakQr),
    );
    expect(
      PdfService.logoQrAtas + PdfService.logoQrTinggi,
      lessThan(PdfService.ukuranKotakQr),
    );
    expect(
      PdfService.logoQrLebar * PdfService.logoQrTinggi,
      lessThan(PdfService.ukuranKotakQr * PdfService.ukuranKotakQr / 3),
    );
    // Kotak QR utuh di dalam halaman, di kanan atas.
    expect(
      PdfService.qrKiri + PdfService.ukuranKotakQr,
      lessThan(595.28),
    );
    // Garis kop berakhir sebelum logo Polri (tidak menempel logo).
    expect(
      PdfService.kopGarisKiri + PdfService.kopGarisLebar,
      lessThan(PdfService.logoPolriKiri),
    );
    expect(PdfService.logoPolriLebar, greaterThan(46));
    // Cap besar asli; ttd menumpang sisi kanan cap.
    expect(PdfService.ukuranCap, greaterThan(140));
    expect(
      PdfService.ttdKiri,
      lessThan(PdfService.capKiri + PdfService.ukuranCap),
    );
    expect(
      PdfService.ttdKiri + PdfService.ttdLebar,
      greaterThan(PdfService.capKiri + PdfService.ukuranCap),
    );

    final bytes = await service.buatPdf(
      contoh(VarianSurat.sjj),
      const Pengaturan(),
    );
    expectSatuHalaman(bytes);
    await File('/tmp/contoh_sjj_tanpa_aset.pdf').writeAsBytes(bytes);
  });
}
