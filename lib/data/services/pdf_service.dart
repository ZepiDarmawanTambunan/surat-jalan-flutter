import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/format_id.dart';
import '../models/aset_dokumen.dart';
import '../models/pengaturan.dart';
import '../models/surat.dart';

/// Pembuat dokumen PDF Surat Keterangan Ditlantas Polda Sumut (A4, 1 halaman).
///
/// Tata letak mengikuti BERKAS DOCX ASLI surat ini (SIJ_BARCODE_MISRAYA)
/// seteliti mungkin: font Arial (dipakai Helvetica bawaan paket `pdf`,
/// metriknya sama dengan Arial), ukuran & posisi teks terukur dari
/// render dokumen aslinya, dan aset gambar (watermark, logo Polri,
/// cap, tanda tangan) diambil langsung dari berkas DOCX tersebut.
/// Isian surat tetap dinamis dari data [Surat] & [Pengaturan].
class PdfService {
  static const _hitam = PdfColor.fromInt(0xff000000);

  /// Merah catatan kaki: merah murni FF0000 seperti dokumen asli.
  static const _merah = PdfColor.fromInt(0xffff0000);
  static const _ungu = PdfColor.fromInt(0xff5b2d8e);
  static const _abuWatermark = PdfColor.fromInt(0xfff0f0f0);

  // ---------------------------------------------------------------------------
  // Ukuran tata letak (pt, dari tepi kiri/atas halaman A4 595,28 x 841,89),
  // terukur dari render berkas DOCX asli.
  // ---------------------------------------------------------------------------

  /// Garis pembagi kop: dari x 26,4 selebar 224,4 pada y ±70,3 —
  /// di antara baris "DIREKTORAT LALU LINTAS" dan alamat.
  static const double kopGarisKiri = 26.4;
  static const double kopGarisAtas = 69.8;
  static const double kopGarisLebar = 224.4;

  /// Kotak logo Polri di kop (gambar aslinya 500x490).
  static const double logoPolriKiri = 263.6;
  static const double logoPolriAtas = 40.1;
  static const double logoPolriLebar = 52.7;
  static const double logoPolriTinggi = 51.4;

  /// Kotak QR SJJ lengkap (termasuk zona heningnya).
  static const double qrKiri = 475.2;
  static const double qrAtas = 30.7;
  static const double ukuranKotakQr = 68.2;

  /// Bantalan putih (quiet zone) di sekeliling modul QR (pt per
  /// sisi). Pada dokumen asli modul QR hampir memenuhi kotaknya
  /// (gambar QR 208x208 px tampil 68,2 pt, modulnya membentang
  /// ±67,2 pt), jadi bantalannya hanya 0,5 pt.
  static const double bantalanQr = 0.5;

  /// Ukuran modul QR itu sendiri (pt, tanpa bantalan).
  static const double ukuranQr = ukuranKotakQr - bantalanQr * 2;

  /// Logo di tengah QR: lambang Ditlantas BIRU berlatar
  /// TRANSPARAN dari gambar QR dokumen asli — di sekeliling
  /// siluet lambangnya ada halo putih tipis (±10 px) sehingga
  /// lambang tidak menyentuh modul barcode, seperti aslinya.
  /// Petak asetnya 108x98 px dari gambar 208x208 px (skala
  /// 68,2/208 pt per px); lambang di dalamnya tetap berukuran
  /// sama seperti aslinya (88x78 px).
  static const double logoQrKiri = 16.4; // 50 px dari tepi kiri QR
  static const double logoQrAtas = 17.4; // 53 px dari tepi atas QR
  static const double logoQrLebar = 35.4; // 108 px
  static const double logoQrTinggi = 32.1; // 98 px

  /// Kotak cap (stempel) asli: 140,9 x 140,9 pt di kiri blok tanda
  /// tangan, digambar DI BELAKANG teks (di dokumen asli cap memang
  /// berada di belakang teks nama, dan tanda tangan di depannya).
  /// Ukuran & posisi dari extent gambar di document.xml DOCX,
  /// terverifikasi dari bbox tinta render dokumen aslinya.
  static const double capKiri = 292.2;
  static const double capAtas = 686.8;
  static const double ukuranCap = 140.9;

  /// Kotak tanda tangan: di dokumen asli 93,1 x 68,7 pt (extent
  /// gambar di document.xml DOCX); atas permintaan pengguna
  /// diperbesar ±40% dari ukuran asli (dua ronde: +12% masih
  /// dinilai kecil) dan tintanya ditebalkan pada berkas asetnya.
  /// Pusat tinta digeser sedikit ke atas agar ujung bawah tinta
  /// tetap di atas nama penandatangan dan ujung atasnya tetap
  /// di bawah baris jabatan; digambar paling depan menumpang
  /// sisi kanan cap.
  static const double ttdKiri = 365.0;
  static const double ttdAtas = 695.4;
  static const double ttdLebar = 130.3;
  static const double ttdTinggi = 96.2;

  /// Tepi kiri & kanan kolom isi surat.
  static const double isiKiri = 62.7;
  static const double isiKanan = 49.3;

  /// Nama berkas unduhan/bagikan, mis. surat-keterangan-001-xi-2026.pdf
  String namaBerkas(Surat surat) {
    if (surat.modeNomor == ModeNomor.manual) {
      final bersih = surat.nomorTampil
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      return 'surat-keterangan-$bersih.pdf';
    }
    final urut = surat.nomorUrut.toString().padLeft(3, '0');
    final romawi = keRomawi(surat.tanggalTerbit.month).toLowerCase();
    return 'surat-keterangan-$urut-$romawi-${surat.tanggalTerbit.year}.pdf';
  }

  /// Membuat PDF. [aset] adalah gambar aktif (bawaan/unggahan); bila
  /// null atau ada yang kosong, elemen terkait jatuh ke gambar vektor/
  /// teks cadangan.
  Future<Uint8List> buatPdf(
    Surat surat,
    Pengaturan pengaturan, {
    AsetDokumen? aset,
  }) async {
    final doc = pw.Document(
      title: 'Surat Keterangan ${surat.nomorTampil}',
      author: 'Ditlantas Polda Sumut',
    );
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => _halaman(surat, pengaturan, aset),
      ),
    );
    return doc.save();
  }

  // ---------------------------------------------------------------------------
  // Latar
  // ---------------------------------------------------------------------------

  pw.Widget _watermark(AsetDokumen? aset) {
    final bg = aset?.bgWatermark;
    if (bg != null) {
      // Gambar latar penuh halaman dari dokumen asli (pola teks
      // "DIT LANTAS POLDA SUMUT" + lambang Ditlantas besar).
      // Digambar sebagai lapisan pertama tumpukan halaman — bukan
      // lewat buildBackground — supaya ikut tampil di pratinjau
      // aplikasi, bukan hanya di berkas PDF & hasil cetak.
      return pw.SizedBox(
        width: PdfPageFormat.a4.width,
        height: PdfPageFormat.a4.height,
        child: pw.Image(
          pw.MemoryImage(bg),
          fit: pw.BoxFit.cover,
          width: PdfPageFormat.a4.width,
          height: PdfPageFormat.a4.height,
        ),
      );
    }
    return pw.SizedBox(
      width: PdfPageFormat.a4.width,
      height: PdfPageFormat.a4.height,
      child: pw.Stack(
        overflow: pw.Overflow.clip,
        children: [
          for (var i = 0; i < 7; i++)
            pw.Positioned(
              left: -60,
              top: 110.0 * i + 30,
              child: pw.Transform.rotate(
                angle: -0.42,
                child: pw.Text(
                  'POLDA SUMUT DIT LANTAS   POLDA SUMUT DIT LANTAS   '
                  'POLDA SUMUT DIT LANTAS',
                  style: const pw.TextStyle(
                    fontSize: 17,
                    color: _abuWatermark,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Halaman: tumpukan lapisan sesuai urutan gambar dokumen asli —
  // watermark (latar) → cap → kop & QR → isi → blok tanda tangan &
  // catatan → tanda tangan paling depan.
  // ---------------------------------------------------------------------------

  pw.Widget _halaman(Surat surat, Pengaturan pengaturan, AsetDokumen? aset) {
    return pw.Stack(
      overflow: pw.Overflow.visible,
      children: [
        // Lapisan paling belakang: watermark sehalaman penuh.
        _watermark(aset),
        // Penentu ukuran tumpukan: seluruh halaman.
        pw.Container(
          width: PdfPageFormat.a4.width,
          height: PdfPageFormat.a4.height,
        ),
        // 1) Cap di belakang teks (seperti dokumen asli).
        if (aset?.logoCap != null)
          pw.Positioned(
            left: capKiri,
            top: capAtas,
            child: pw.Image(
              pw.MemoryImage(aset!.logoCap!),
              width: ukuranCap,
              height: ukuranCap,
              fit: pw.BoxFit.contain,
            ),
          )
        else
          pw.Positioned(
            left: capKiri + 6,
            top: capAtas + 6,
            child: _stempelTeks(),
          ),
        // 2) Kop: teks, garis, logo, QR.
        ..._kop(surat, pengaturan, aset),
        // 3) Isi surat (judul s.d. keperluan).
        pw.Positioned(
          left: 0,
          right: 0,
          top: 99,
          child: _isiSurat(surat),
        ),
        // 4) Blok tanda tangan (teks) & nama penandatangan.
        pw.Positioned(
          left: 314.3,
          top: 655.2,
          child: pw.SizedBox(
            width: 239.8,
            child: _blokTandaTangan(surat, pengaturan),
          ),
        ),
        pw.Positioned(
          left: 330,
          top: 769.5,
          child: pw.SizedBox(
            width: 224,
            child: pw.RichText(
            textAlign: pw.TextAlign.center,
            text: pw.TextSpan(
              children: [
                pw.TextSpan(
                  text: pengaturan.namaPenandatangan,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    decoration: pw.TextDecoration.underline,
                  ),
                ),
                pw.TextSpan(
                  text: ' ${pengaturan.pangkatNrp}',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
        // 5) Catatan kaki merah di kiri bawah.
        pw.Positioned(
          left: 30,
          top: 729.8,
          child: pw.SizedBox(width: 277, child: _catatan()),
        ),
        // 6) Tanda tangan paling depan, menumpang sisi kanan cap —
        // persis susunan dokumen aslinya.
        if (aset?.ttd != null)
          pw.Positioned(
            left: ttdKiri,
            top: ttdAtas,
            child: pw.Image(
              pw.MemoryImage(aset!.ttd!),
              width: ttdLebar,
              height: ttdTinggi,
              fit: pw.BoxFit.contain,
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Kop
  // ---------------------------------------------------------------------------

  /// Baris-baris teks kop surat (dipakai PDF dan diuji langsung).
  /// Daerah & alamat mengikuti pengaturan.
  static List<String> barisKop(Pengaturan pengaturan) => [
        'KEPOLISIAN NEGARA REPUBLIK INDONESIA',
        'DAERAH ${pengaturan.namaDaerah.trim().toUpperCase()}',
        'DIREKTORAT LALU LINTAS',
        pengaturan.alamatKantor.trim(),
      ];

  /// Kop surat dokumen asli: empat baris teks Arial tebal 9 pt
  /// (alamat 8 pt) di kiri atas — di dokumen aslinya teks kop
  /// direntangkan horizontal ±1,2x, ditiru di sini dengan
  /// `letterSpacing` — garis pembagi di bawah baris ketiga, logo
  /// Polri di tengah, dan QR khusus SJJ di kanan atas.
  List<pw.Widget> _kop(Surat surat, Pengaturan pengaturan, AsetDokumen? aset) {
    final baris = barisKop(pengaturan);
    pw.Widget teks(double kiri, double atas, String isi, pw.TextStyle gaya) =>
        pw.Positioned(left: kiri, top: atas, child: pw.Text(isi, style: gaya));
    final tebal9 = pw.TextStyle(
      fontSize: 9,
      fontWeight: pw.FontWeight.bold,
      letterSpacing: 1.0,
    );
    return [
      teks(25.9, 28.5, baris[0], tebal9),
      teks(
        66.0,
        42.6,
        baris[1],
        pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      teks(
        68.9,
        57.2,
        baris[2],
        pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      // Garis pembagi kop, tepat di antara baris direktorat & alamat.
      pw.Positioned(
        left: kopGarisKiri,
        top: kopGarisAtas,
        child: pw.Container(
          width: kopGarisLebar,
          height: 1.1,
          color: _hitam,
        ),
      ),
      teks(
        58.8,
        71.2,
        baris[3].toUpperCase(),
        pw.TextStyle(fontSize: 8, letterSpacing: 0.85),
      ),
      // Logo Polri.
      pw.Positioned(
        left: logoPolriKiri,
        top: logoPolriAtas,
        child: _lambang(aset),
      ),
      // QR khusus SJJ di kanan atas.
      if (surat.varian.denganBarcode)
        pw.Positioned(
          left: qrKiri,
          top: qrAtas,
          child: _qrDenganLogo(surat, aset),
        ),
    ];
  }

  pw.Widget _lambang(AsetDokumen? aset) {
    final logo = aset?.logoPolri;
    if (logo != null) {
      return pw.Image(
        pw.MemoryImage(logo),
        width: logoPolriLebar,
        height: logoPolriTinggi,
        fit: pw.BoxFit.contain,
      );
    }
    return pw.SizedBox(
      width: logoPolriLebar,
      height: logoPolriTinggi,
      child: pw.CustomPaint(
        size: const PdfPoint(logoPolriLebar, logoPolriTinggi),
        painter: gambarPerisai,
      ),
    );
  }

  /// QR code SJJ dengan koreksi error TINGGI dan logo Ditlantas
  /// biru di tengahnya — lambang yang sama seperti QR pada
  /// dokumen aslinya (dipotong dari berkas DOCX): latarnya
  /// transparan dengan halo putih mengikuti siluet lambang,
  /// sehingga lambang tidak menyentuh modul barcode.
  pw.Widget _qrDenganLogo(Surat surat, AsetDokumen? aset) {
    final qr = pw.BarcodeWidget(
      color: _hitam,
      barcode: pw.Barcode.qrCode(
        errorCorrectLevel: pw.BarcodeQRCorrectionLevel.high,
      ),
      data: 'Nomor: ${surat.nomorTampil}\n'
          'Nama: ${surat.nama}\n'
          'No. Polisi: ${surat.nomorPolisi}',
      width: ukuranQr,
      height: ukuranQr,
    );
    final logo = aset?.logoQr;
    return pw.Container(
      width: ukuranKotakQr,
      height: ukuranKotakQr,
      color: PdfColors.white,
      child: pw.Stack(
        children: [
          pw.Positioned(
            left: bantalanQr,
            top: bantalanQr,
            child: qr,
          ),
          if (logo != null)
            pw.Positioned(
              left: logoQrKiri,
              top: logoQrAtas,
              child: pw.Image(
                pw.MemoryImage(logo),
                width: logoQrLebar,
                height: logoQrTinggi,
                fit: pw.BoxFit.fill,
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Isi surat
  // ---------------------------------------------------------------------------

  static const _gayaIsi = pw.TextStyle(fontSize: 12.5);
  static const _gayaIsiKecil = pw.TextStyle(fontSize: 12);

  static const _gayaKecil = pw.TextStyle(fontSize: 11.5);

  /// Baris nomor surat mengikuti pola spasi dokumen asli:
  /// "Nomor:   /   1025  /   XI   / 2026/ LANTAS".
  String _teksNomor(Surat surat) {
    if (surat.modeNomor == ModeNomor.manual) {
      return 'Nomor: ${surat.nomorTampil}';
    }
    final urut = surat.nomorUrut.toString().padLeft(3, '0');
    final romawi = keRomawi(surat.tanggalTerbit.month);
    return 'Nomor:   /   $urut  /   $romawi   / ${surat.tanggalTerbit.year}/ '
        'LANTAS';
  }

  pw.Widget _isiSurat(Surat surat) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 2),
          child: pw.Center(
            child: pw.Text(
              'SURAT KETERANGAN',
            style: pw.TextStyle(
              fontSize: 15,
              // Judul pada dokumen asli rapat (spacing antarhuruf
              // -2 twips pada berkas DOCX), BUKAN terentang —
              // letterSpacing besar membuat huruf berjarak renggang
              // ("ada space") dan sudah dihilangkan mengikuti
              // aslinya atas permintaan pengguna.
              letterSpacing: -0.1,
              decoration: pw.TextDecoration.underline,
              ),
            ),
          ),
        ),
        pw.Center(
          child: pw.Text(
            _teksNomor(surat),
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
        ),
        pw.SizedBox(height: 7),

        // 1. Dasar
        _kepalaBagian('1.', 'Dasar :'),
        pw.SizedBox(height: 3.3),
        _itemHuruf(
          'a',
          'Undang - Undang Republik Indonesia No. 2 Tahun 2002, tentang '
          'Kepolisian Negara Republik Indonesia, pasal 14 ayat (1) huruf K '
          'dan pasal 15 ayat (1) huruf K.',
          rata: pw.TextAlign.justify,
        ),
        _itemHuruf(
          'b',
          'Undang - Undang Republik Indonesia No. 22 tahun 2009, tentang '
          'Lalu Lintas dan angkutan jalan, pasal 71. Perihal kewajiban '
          'pemilik kendaraan bermotor melapor kepada Polri.',
          rata: pw.TextAlign.justify,
        ),
        pw.SizedBox(height: 0.5),
        _itemHuruf(
          'c',
          'PP. No. 80 Tahun 2012 mengatur tata cara pemeriksaan kenderaan '
          'bermotor di jalan dan penindakan pelanggaran lalu lintas dan '
          'angkutan jalan',
          rata: pw.TextAlign.justify,
        ),
        pw.SizedBox(height: 4.3),

        // 2. Pemohon & kendaraan
        _kepalaBagian(
          '2.',
          'Telah datang ke Subdit Gakkum Ditlantas Polda Sumut :',
        ),
        pw.SizedBox(height: 5.6),
        _barisData(
          'Nama',
          surat.nama,
          gayaLabel: _gayaIsi,
          gayaNilai: pw.TextStyle(
            fontSize: 12.5,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4.5),
        _barisData(
          'Pekerjaan',
          surat.pekerjaan,
          gayaLabel: _gayaIsiKecil,
          gayaNilai: _gayaIsiKecil,
        ),
        pw.SizedBox(height: 1),
        _barisData(
          'Alamat',
          surat.alamat,
          gayaLabel: _gayaIsiKecil,
          gayaNilai: _gayaIsiKecil,
        ),
        pw.SizedBox(height: 1),
        _barisData(
          'No. Ktp',
          surat.noKtp,
          gayaLabel: _gayaIsiKecil,
          gayaNilai: _gayaIsiKecil,
        ),
        pw.SizedBox(height: 4.4),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 81.4),
          child: pw.Text(
            'Melaporkan / menerangkan Identitas Kendaraan Bermotor:',
            style: _gayaIsiKecil,
          ),
        ),
        pw.SizedBox(height: 5),
        _barisKendaraan('a. Nomor Polisi', surat.nomorPolisi, tebal: true),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('b. Merek Kendaraan', surat.merekKendaraan,
            tebal: true),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('c. Jenis Kendaraan', surat.jenisKendaraan,
            tebal: true),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('d. Nomor Rangka', surat.nomorRangka),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('e. Nomor Mesin', surat.nomorMesin),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('f. Warna', surat.warna),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('g. Atas Nama Kendaraan', surat.atasNamaKendaraan,
            tebal: true),
        pw.SizedBox(height: 0.15),
        _barisKendaraan('h. Alamat Kendaraan', surat.alamatKendaraan),
        pw.SizedBox(height: 3.5),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 81.4),
          child: pw.Text(
            'Bahwa Kendaraan Bermotor tersebut di atas :',
            style: _gayaIsiKecil,
          ),
        ),
        pw.SizedBox(height: 0.2),
        _itemHuruf('a', 'Bukti registrasi (STNK) hilang atau rusak;'),
        pw.SizedBox(height: 0.3),
        _itemHuruf(
          'b',
          'Spesifikasi teknis atau fungsi kendaraan bermotor diubah;',
        ),
        pw.SizedBox(height: 0.3),
        _itemHuruf('c', 'Kepemilikan kendaraan bermotor beralih; atau'),
        pw.SizedBox(height: 0.3),
        _itemHuruf(
          'd',
          'Kendaraan bermotor digunakan secara terus menerus lebih dari 3 '
          '(tiga) bulan diluar wilayah Kendaraan registrasi.',
        ),
        pw.SizedBox(height: 5),

        // 3. Keperluan
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 81.4),
          child: pw.Text(
            '3. Diberikan surat keterangan untuk ;',
            style: _gayaIsi,
          ),
        ),
        // Pitch baris bagian 3 pada dokumen asli lebih rapat dari
        // tinggi baris alami font (12,1 & 12,6 pt), jadi kedua baris
        // ini dibungkus SizedBox penentu tinggi.
        pw.SizedBox(height: 12.1, child: _barisKeperluan()),
        pw.SizedBox(
          height: 12.6,
          child: _itemHurufKecil(
            'b',
            'Surat keterangan ini berlaku 1 bulan sejak tanggal '
            'dikeluarkan.',
          ),
        ),
        // Butir c pada dokumen asli mengalir di kolom sempit di kiri
        // blok tanda tangan, dengan jeda baris persis seperti ini
        // (satu teks multi-baris; spasi awal meniru indentasi
        // lanjutan aslinya, lineSpacing merapatkan pitch-nya).
        pw.SizedBox(
          height: 53.2,
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(left: 100.1),
            child: pw.Text(
              'c. Surat keterangan ini tidak dapat\n'
            '    digunakan untuk pelanggaran/\n'
            '     kejahatan, pelaku tindak pidana,\n'
            '     nopol palsu, nopol ganda, curanmor\n'
              '     dan tindak pidana lainnya.',
              style: const pw.TextStyle(fontSize: 11.5, lineSpacing: -2.3),
            ),
          ),
        ),
        pw.SizedBox(height: 1),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 98.1),
          child: pw.Text(
            'd. Surat keterangan ini berlaku\n'
            'di wilayah hukum Polda Sumatera Utara.',
            style: const pw.TextStyle(fontSize: 11.5, lineSpacing: -2.7),
          ),
        ),
      ],
    );
  }

  /// Kepala bagian bernomor ("1. Dasar :", "2. Telah datang ... :"):
  /// nomor di tepi kiri isi (62,7), teks mulai ±78.
  pw.Widget _kepalaBagian(String nomor, String teks) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: isiKiri, right: isiKanan),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 15, child: pw.Text(nomor, style: _gayaIsi)),
          pw.Expanded(child: pw.Text(teks, style: _gayaIsi)),
        ],
      ),
    );
  }

  /// Butir berhuruf dengan indentasi gantung: huruf di x 100,1,
  /// teks mulai x 116,1 dan baris lanjutan sejajar x 116,1.
  pw.Widget _itemHuruf(
    String huruf,
    String teks, {
    pw.TextAlign rata = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 100.1, right: isiKanan),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 16, child: pw.Text('$huruf.', style: _gayaIsi)),
          pw.Expanded(
            child: pw.Text(teks, style: _gayaIsi, textAlign: rata),
          ),
        ],
      ),
    );
  }

  pw.Widget _itemHurufKecil(String huruf, String teks) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 100.1, right: isiKanan),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 16, child: pw.Text('$huruf.', style: _gayaKecil)),
          pw.Expanded(child: pw.Text(teks, style: _gayaKecil)),
        ],
      ),
    );
  }

  /// Baris data pemohon: label mulai x 99,4, tanda ":" di x 243,6,
  /// nilai mulai x 250,3.
  pw.Widget _barisData(
    String label,
    String nilai, {
    required pw.TextStyle gayaLabel,
    required pw.TextStyle gayaNilai,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 99.4, right: isiKanan),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 144.2, child: pw.Text(label, style: gayaLabel)),
          pw.Text(':', style: gayaLabel),
          pw.SizedBox(width: 3.2),
          pw.Expanded(child: pw.Text(nilai, style: gayaNilai)),
        ],
      ),
    );
  }

  /// Baris data kendaraan: label (sudah termasuk huruf a-h) mulai
  /// x 100,1, tanda ":" di x 243,6, nilai mulai x 250,3.
  pw.Widget _barisKendaraan(String label, String nilai, {bool tebal = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 100.1, right: isiKanan),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 143.5, child: pw.Text(label, style: _gayaIsi)),
          pw.Text(':', style: _gayaIsi),
          pw.SizedBox(width: 3.2),
          pw.Expanded(
            child: pw.Text(
              nilai,
              style: tebal
                  ? pw.TextStyle(
                      fontSize: 12.5,
                      fontWeight: pw.FontWeight.bold,
                    )
                  : _gayaIsiKecil,
            ),
          ),
        ],
      ),
    );
  }

  /// Butir a bagian 3: "a. Keperluan : <b>Pengurusan ...</b>".
  pw.Widget _barisKeperluan() {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 100.1, right: isiKanan),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 16,
            child: pw.Text('a.', style: _gayaKecil),
          ),
          pw.SizedBox(
            width: 67,
            child: pw.Text('Keperluan :', style: _gayaKecil),
          ),
          pw.Expanded(
            child: pw.Text(
              'Pengurusan surat-surat kendaraan bermotor.',
              style: pw.TextStyle(
                fontSize: 11.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Blok tanda tangan & catatan
  // ---------------------------------------------------------------------------

  /// Empat baris teks blok tanda tangan (kanan, di samping butir c
  /// bagian 3). Baris tanggal pada dokumen asli direntangkan
  /// (justify) selebar bloknya.
  pw.Widget _blokTandaTangan(Surat surat, Pengaturan pengaturan) {
    final tebal11 = pw.TextStyle(
      fontSize: 11,
      fontWeight: pw.FontWeight.bold,
    );
    final t = surat.tanggalTerbit;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Dikeluarkan di : ${pengaturan.kota}', style: tebal11),
        // Baris tanggal dokumen asli memakai spasi-spasi lebar
        // di antara unsurnya: "pada tanggal   :      12        November
        // 2026" — ditiru persis dengan spasi harfiah.
        pw.Text(
          'pada tanggal   :      ${t.day}        '
          '${namaBulanId[t.month - 1]}        ${t.year}',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: -0.1,
            decoration: pw.TextDecoration.underline,
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 4.1),
          child: pw.Text(
            pengaturan.anBaris,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              letterSpacing: -0.2,
            ),
          ),
        ),
        // Baris jabatan (mis. "KASUBDIT GAKKUM") rata TENGAH
        // selebar blok — permintaan pengguna; baris lain blok ini
        // tetap rata kiri seperti dokumen aslinya.
        pw.SizedBox(
          width: 239.8,
          child: pw.Text(
            pengaturan.jabatan,
            style: tebal11,
            textAlign: pw.TextAlign.center,
          ),
        ),
      ],
    );
  }

  /// Catatan kaki merah dokumen asli (FF0000): judul 11,5 pt,
  /// butir 10,5 pt dengan "STNK"/"BPKB" tebal pada butir a.
  /// letterSpacing -0,3 mengompensasi metrik Helvetica (paket pdf)
  /// yang lebih lebar dari Arial dokumen asli: tanpa ini baris
  /// butir b berakhir di x 305 dan MENYENTUH lingkaran cap (tepi
  /// cap di ketinggian baris itu x 294,3); pada dokumen asli
  /// baris yang sama berakhir di x 291,8 — tidak menyentuh cap.
  pw.Widget _catatan() {
    const gaya = pw.TextStyle(
      fontSize: 10.5,
      color: _merah,
      letterSpacing: -0.3,
    );
    // Judul di x 30 (tepi kotak), butir-butir menjorok: huruf di
    // x 50,7 dan teks di x 63,4 seperti dokumen asli.
    pw.Widget item(String huruf, pw.Widget isi) => pw.Padding(
          padding: const pw.EdgeInsets.only(left: 20.7),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: 12.7, child: pw.Text('$huruf.', style: gaya)),
              pw.Expanded(child: isi),
            ],
          ),
        );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Catatan :',
          style: const pw.TextStyle(fontSize: 11.5, color: _merah),
        ),
        item(
            'a',
            // Butir a pada dokumen asli memang dua baris terpisah:
            // "Fotocopy STNK dan BPKB" lalu "terlampir disurat
            // keterangan." di baris berikutnya.
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.RichText(
                  text: pw.TextSpan(
                    style: gaya,
                    children: [
                      const pw.TextSpan(text: 'Fotocopy '),
                      pw.TextSpan(
                        text: 'STNK',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                      const pw.TextSpan(text: ' dan '),
                      pw.TextSpan(
                        text: 'BPKB',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                pw.Text('terlampir di surat keterangan.', style: gaya),
              ],
            ),
          ),
          item(
            'b',
            pw.Text(
              'Surat keterangan ini tidak sebagai pengganti STNK.',
              style: gaya,
            ),
          ),
          item(
            'c',
            pw.Text(
              'Surat keterangan ini berlaku sesuai dengan peraturan '
              'perundang-undangan yang berlaku.',
              style: gaya,
            ),
          ),
      ],
    );
  }

  /// Stempel teks cadangan bila gambar cap tidak tersedia: lingkaran
  /// ungu sebesar cap asli di posisi cap asli.
  pw.Widget _stempelTeks() {
    const gayaKecil = pw.TextStyle(fontSize: 8, color: _ungu);
    return pw.Container(
      width: ukuranCap - 12,
      height: ukuranCap - 12,
      decoration: pw.BoxDecoration(
        shape: pw.BoxShape.circle,
        border: pw.Border.all(color: _ungu, width: 2),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text('POLRI DAERAH', style: gayaKecil),
          pw.Text('SUMATERA UTARA', style: gayaKecil),
          pw.SizedBox(height: 3),
          pw.Text(
            'DIREKTUR',
            style: pw.TextStyle(
              fontSize: 16,
              color: _ungu,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text('DIREKTORAT', style: gayaKecil),
          pw.Text('LALU LINTAS', style: gayaKecil),
        ],
      ),
    );
  }
}

/// Perisai sederhana lambang kop: perisai emas dengan bintang di tengah.
///
/// Di paket `pdf`, `CustomPainter` adalah typedef fungsi
/// `void Function(PdfGraphics, PdfPoint)` — bukan class.
void gambarPerisai(PdfGraphics canvas, PdfPoint size) {
  final w = size.x;
  final h = size.y;
  final emas = PdfColor.fromHex('#c9a227');
  final gelap = PdfColor.fromHex('#1f3a5f');

  canvas
    ..setFillColor(emas)
    ..setStrokeColor(gelap)
    ..setLineWidth(1.2)
    ..moveTo(w * 0.08, h * 0.98)
    ..lineTo(w * 0.92, h * 0.98)
    ..curveTo(w * 0.92, h * 0.55, w * 0.78, h * 0.22, w * 0.5, h * 0.02)
    ..curveTo(w * 0.22, h * 0.22, w * 0.08, h * 0.55, w * 0.08, h * 0.98)
    ..closePath()
    ..fillAndStrokePath();

  // Bintang lima di tengah perisai.
  final cx = w * 0.5;
  final cy = h * 0.58;
  final rLuar = w * 0.27;
  final rDalam = w * 0.11;
  canvas.setFillColor(gelap);
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? rLuar : rDalam;
    final sudut = math.pi / 2 + i * math.pi / 5;
    final x = cx + r * math.cos(sudut);
    final y = cy + r * math.sin(sudut);
    if (i == 0) {
      canvas.moveTo(x, y);
    } else {
      canvas.lineTo(x, y);
    }
  }
  canvas
    ..closePath()
    ..fillPath();
}
