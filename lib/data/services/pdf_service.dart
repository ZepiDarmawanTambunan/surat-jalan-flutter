import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/format_id.dart';
import '../models/aset_dokumen.dart';
import '../models/pengaturan.dart';
import '../models/surat.dart';

/// Pembuat dokumen PDF Surat Keterangan Ditlantas Polda Sumut (A4, 1 halaman).
class PdfService {
  static const _hitam = PdfColor.fromInt(0xff000000);
  static const _merah = PdfColor.fromInt(0xffc00000);
  static const _ungu = PdfColor.fromInt(0xff5b2d8e);
  static const _abuWatermark = PdfColor.fromInt(0xfff0f0f0);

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
  /// teks cadangan seperti versi sebelumnya.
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
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(52, 30, 52, 26),
          buildBackground: (_) => _watermark(aset),
        ),
        build: (_) => _isiSurat(surat, pengaturan, aset),
      ),
    );
    return doc.save();
  }

  // ---------------------------------------------------------------------------
  // Latar & lambang
  // ---------------------------------------------------------------------------

  pw.Widget _watermark(AsetDokumen? aset) {
    final bg = aset?.bgWatermark;
    if (bg != null) {
      // Gambar latar penuh halaman (sudah memuat pola teks + lambang
      // Ditlantas besar di tengah, jadi tidak ditambah watermark lain).
      return pw.FullPage(
        ignoreMargins: true,
        child: pw.Image(
          pw.MemoryImage(bg),
          fit: pw.BoxFit.cover,
          width: PdfPageFormat.a4.width,
          height: PdfPageFormat.a4.height,
        ),
      );
    }
    return pw.FullPage(
      ignoreMargins: true,
      child: pw.Stack(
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

  pw.Widget _lambang(AsetDokumen? aset) {
    final logo = aset?.logoPolri;
    if (logo != null) {
      return pw.Image(
        pw.MemoryImage(logo),
        width: ukuranLogoPolri,
        height: ukuranLogoPolri,
        fit: pw.BoxFit.contain,
      );
    }
    return pw.SizedBox(
      width: 50,
      height: 54,
      child: pw.CustomPaint(
        size: const PdfPoint(50, 54),
        painter: gambarPerisai,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Isi surat
  // ---------------------------------------------------------------------------

  pw.Widget _isiSurat(Surat surat, Pengaturan pengaturan, AsetDokumen? aset) {
    const gayaDasar = pw.TextStyle(fontSize: 10.5);
    final tebal = pw.TextStyle(
      fontSize: 10.5,
      fontWeight: pw.FontWeight.bold,
    );
    final tebalKecil = pw.TextStyle(
      fontSize: 9.5,
      fontWeight: pw.FontWeight.bold,
    );

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _kop(surat, pengaturan, aset),
        // Jarak kop -> judul diukur dari foto acuan asli: alamat
        // berakhir ±80 pt dan judul mulai ±100 pt dari atas halaman.
        pw.SizedBox(height: jarakKopKeJudul),
        pw.Center(
          child: pw.Text(
            'SURAT KETERANGAN',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              decoration: pw.TextDecoration.underline,
            ),
          ),
        ),
        pw.SizedBox(height: 1),
        pw.Center(
          child: pw.Text(
            'Nomor: ${surat.nomorTampil}',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(height: 7),

        // 1. Dasar
        pw.Text('1. Dasar :', style: tebal),
        _itemHuruf(
          'a',
          'Undang-Undang Republik Indonesia No. 2 Tahun 2002, tentang '
          'Kepolisian Negara Republik Indonesia, pasal 14 ayat (1) huruf K '
          'dan pasal 15 ayat (1) huruf K.',
        ),
        _itemHuruf(
          'b',
          'Undang-Undang Republik Indonesia No. 22 tahun 2009, tentang Lalu '
          'Lintas dan angkutan jalan, pasal 71. Perihal kewajiban pemilik '
          'kendaraan bermotor melapor kepada Polri.',
        ),
        _itemHuruf(
          'c',
          'PP. No. 80 Tahun 2012 mengatur tata cara pemeriksaan kendaraan '
          'bermotor di jalan dan penindakan pelanggaran lalu lintas dan '
          'angkutan jalan',
        ),
        pw.SizedBox(height: 4),

        // 2. Pemohon & kendaraan
        pw.Text(
          '2. Telah datang ke Subdit Gakkum Ditlantas Polda Sumut :',
          style: tebal,
        ),
        _barisData('Nama', surat.nama, tebal),
        _barisData('Pekerjaan', surat.pekerjaan, tebal),
        _barisData('Alamat', surat.alamat, tebal),
        _barisData('No. Ktp', surat.noKtp, tebal),
        pw.SizedBox(height: 3),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 16),
          child: pw.Text(
            'Melaporkan / menerangkan Identitas Kendaraan Bermotor:',
            style: gayaDasar,
          ),
        ),
        _barisData('a. Nomor Polisi', surat.nomorPolisi, tebal),
        _barisData('b. Merek Kendaraan', surat.merekKendaraan, tebal),
        _barisData('c. Jenis Kendaraan', surat.jenisKendaraan, tebal),
        _barisData('d. Nomor Rangka', surat.nomorRangka, tebal),
        _barisData('e. Nomor Mesin', surat.nomorMesin, tebal),
        _barisData('f. Warna', surat.warna, tebal),
        _barisData('g. Atas Nama Kendaraan', surat.atasNamaKendaraan, tebal),
        _barisData('h. Alamat Kendaraan', surat.alamatKendaraan, tebal),
        pw.SizedBox(height: 3),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 16),
          child: pw.Text(
            'Bahwa Kendaraan Bermotor tersebut di atas :',
            style: gayaDasar,
          ),
        ),
        _itemHuruf('a', 'Bukti registrasi (STNK) hilang atau rusak;'),
        _itemHuruf(
          'b',
          'Spesifikasi teknis atau fungsi kendaraan bermotor diubah;',
        ),
        _itemHuruf('c', 'Kepemilikan kendaraan bermotor beralih; atau'),
        _itemHuruf(
          'd',
          'Kendaraan bermotor digunakan secara terus menerus lebih dari 3 '
          '(tiga) bulan diluar wilayah Kendaraan registrasi.',
        ),
        pw.SizedBox(height: 4),

        // 3. Keperluan
        pw.Text('3. Diberikan surat keterangan untuk ;', style: tebal),
        _barisKeperluan(tebal),
        _itemHuruf(
          'b',
          'Surat keterangan ini berlaku 1 bulan sejak tanggal dikeluarkan.',
        ),
        _itemHuruf(
          'c',
          'Surat keterangan ini tidak dapat digunakan untuk pelanggaran/'
          'kejahatan, pelaku tindak pidana, nopol palsu, nopol ganda, '
          'curanmor dan tindak pidana lainnya.',
        ),
        _itemHuruf(
          'd',
          'Surat keterangan ini berlaku di wilayah hukum Polda Sumatera '
          'Utara.',
        ),
        pw.SizedBox(height: 6),

        // Bawah: catatan (kiri) & tanda tangan (kanan)
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(width: 218, child: _catatan()),
            pw.SizedBox(width: 14),
            pw.Expanded(
              child: _blokTandaTangan(surat, pengaturan, tebalKecil, aset),
            ),
          ],
        ),
      ],
    );
  }

  /// Baris-baris teks kop surat (dipakai PDF dan diuji langsung).
  /// Daerah & alamat mengikuti pengaturan.
  static List<String> barisKop(Pengaturan pengaturan) => [
        'KEPOLISIAN NEGARA REPUBLIK INDONESIA',
        'DAERAH ${pengaturan.namaDaerah.trim().toUpperCase()}',
        'DIREKTORAT LALU LINTAS',
        pengaturan.alamatKantor.trim(),
      ];

  /// Lebar blok teks kop di sisi kiri halaman (pt). Teks di dalam blok
  /// rata tengah terhadap blok ini — bukan terhadap halaman. Lebar ini
  /// dipilih (seperti dokumen asli) agar baris terpanjang kop berakhir
  /// sebelum lambang Polri di tengah halaman, tanpa bertabrakan.
  static const double lebarBlokKop = 220;

  /// Lebar garis pembagi kop (pt): selebar blok teks, sesuai
  /// panjang teks kop-nya. Garis ini TIDAK dipendekkan untuk
  /// menghindari logo — yang digeser adalah logonya (lihat
  /// [geserLogoPolriKanan]), sesuai permintaan pemilik dokumen.
  static const double lebarGarisKop = lebarBlokKop;

  /// Geser logo Polri ke kanan (pt) dari tengah halaman. Sedikit
  /// saja: tanpa geser, tepi kiri logo (52 pt di tengah halaman)
  /// jatuh tepat di ujung garis kop 220 pt sehingga garis MENEMPEL
  /// ke logo (jarak terukur 0,4 pt). Geser 10 pt memberi jarak
  /// ±9,5 pt — cukup tidak kena, dan logo tetap tampak di tengah
  /// secara proporsional.
  static const double geserLogoPolriKanan = 10;

  /// Blok teks kop: menempel di sisi kiri halaman, setiap baris teks
  /// RATA TENGAH di dalam blok (perataan teks ≠ posisi blok).
  pw.Widget _blokTeksKop(List<String> baris) {
    pw.Widget teks(String isi, pw.TextStyle gaya) => pw.Text(
          isi,
          style: gaya,
          textAlign: pw.TextAlign.center,
        );
    return pw.SizedBox(
      width: lebarBlokKop,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          teks(
            baris[0],
            pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          teks(
            baris[1],
            pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          teks(
            baris[2],
            pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          // Garis bawah kop: selebar [lebarGarisKop] (= blok teks)
          // dari margin kiri, bukan selebar halaman, tepat di antara
          // baris direktorat dan alamat — seperti dokumen asli.
          // Alamat berada di bawah garis.
          pw.SizedBox(height: 1.5),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Container(
              width: lebarGarisKop,
              height: 1.2,
              color: _hitam,
            ),
          ),
          pw.SizedBox(height: 1.5),
          teks(baris[3], const pw.TextStyle(fontSize: 8.5)),
        ],
      ),
    );
  }

  /// Ukuran QR SJJ itu sendiri (pt, tanpa bantalan).
  static const double ukuranQr = 66;

  /// Bantalan putih (quiet zone) di sekeliling QR (pt per sisi). QR
  /// yang menempel persis ke tepi layout mudah terlihat terpotong dan
  /// sulit dipindai, jadi modul QR tidak pernah menyentuh tepi kotak.
  static const double bantalanQr = 5;

  /// Ukuran kotak QR lengkap dengan quiet zone-nya (pt). Di kop,
  /// kotak ini MENGAMBANG sebagai Positioned pada Stack yang
  /// overflow-nya visible (lihat [_kop]), jadi ukurannya tidak
  /// menggelembungkan tinggi pita kop dan tidak ada sisi QR yang
  /// terpotong.
  static const double ukuranKotakQr = ukuranQr + bantalanQr * 2;

  /// Ukuran logo Polri di kop (pt). Diukur dari foto acuan asli:
  /// inti emas lambang ±48 pt — sebelumnya 46 pt untuk seluruh
  /// gambar sehingga lambang tampil lebih kecil dari acuan.
  static const double ukuranLogoPolri = 52;

  /// Geser turun logo Polri dari atas pita kop (pt). Di foto acuan,
  /// pusat lambang berada ±62 pt dari atas halaman (±32 pt dari
  /// atas kop) — sedikit di bawah pusat blok teks kop, bukan tepat
  /// di pusat pita kop.
  static const double geserLogoKop = 6;

  /// Jarak dari bawah blok teks kop ke judul 'SURAT KETERANGAN'
  /// (pt). Di foto acuan: alamat berakhir ±80 pt, judul mulai
  /// ±100 pt dari atas halaman.
  static const double jarakKopKeJudul = 18;

  /// Diameter lencana BULAT berisi logo Ditlantas di tengah QR (pt).
  /// Seperti barcode instansi pada umumnya, logonya duduk di dalam
  /// lingkaran putih — bukan petak putih persegi — supaya modul QR
  /// di sudut-sudut petak lama kembali terlihat melingkari logo.
  /// Diameter ini menutup ±7% luas QR, jauh di bawah daya pulih
  /// koreksi error level tinggi QR-nya.
  static const double ukuranLencanaQr = 20;

  /// Kop surat seperti dokumen asli: blok teks di sisi KIRI halaman
  /// (teksnya rata tengah di dalam blok, dengan garis bawah selebar
  /// blok di antara baris direktorat dan alamat), logo Polri tepat di
  /// TENGAH halaman, dan QR khusus SJJ di kanan atas dengan logo
  /// Ditlantas di tengahnya, seperti barcode instansi.
  ///
  /// Susunan Stack-nya disengaja begini (gabungan perbaikan QR
  /// ter-crop + penyesuaian jarak terhadap foto acuan asli):
  /// tinggi pita kop ditentukan HANYA oleh blok teks (±52 pt), sama
  /// seperti acuan (blok teks ±31–80 pt dari atas halaman). Kotak QR
  /// 76 pt dan logo Polri diletakkan sebagai Positioned yang
  /// mengambang, dan Stack memakai `overflow: visible` — tanpa itu,
  /// Stack paket `pdf` bawaan-nya memotong (Overflow.clip) anak yang
  /// meluber sehingga bagian bawah QR dulu terpotong; dengan
  /// visible, QR tampil utuh meluber ke area kosong di kanan bawah
  /// kop (di acuan pun QR berakhir ±97 pt, di bawah blok teks).
  /// Kotak QR di dalam Row penentu tinggi pernah dicoba, tapi pita
  /// kop jadi 76 pt sehingga logo dan judul terdorong ±13 pt lebih
  /// jauh dari acuan — susunan mengambang ini yang cocok.
  /// Logo Polri: di tengah halaman secara horizontal, digeser turun
  /// [geserLogoKop] agar pusatnya sejajar acuan (±62 pt).
  pw.Widget _kop(Surat surat, Pengaturan pengaturan, AsetDokumen? aset) {
    final baris = barisKop(pengaturan);
    return pw.Stack(
      overflow: pw.Overflow.visible,
      children: [
        // Lapisan dasar (satu-satunya penentu tinggi pita kop):
        // blok teks kiri + ruang kosong tengah & kanan.
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _blokTeksKop(baris),
            pw.Expanded(child: pw.SizedBox()),
          ],
        ),
        // Logo Polri mengambang: tengah horizontal halaman digeser
        // sedikit ke kanan ([geserLogoPolriKanan], lewat left =
        // 2x geser agar pusatnya bergeser tepat sebesar itu) supaya
        // tepi kirinya tidak kena ujung garis kop; pusat
        // vertikalnya ±62 pt dari atas halaman seperti acuan.
        pw.Positioned(
          left: geserLogoPolriKanan * 2,
          right: 0,
          top: geserLogoKop,
          child: pw.Center(child: _lambang(aset)),
        ),
        // QR khusus SJJ mengambang di kanan atas; meluber ke bawah
        // melewati tinggi pita kop tanpa terpotong (overflow
        // visible) dan tanpa menggeser judul di bawahnya.
        if (surat.varian.denganBarcode)
          pw.Positioned(
            right: 0,
            top: 0,
            child: _qrDenganLogo(surat, aset),
          ),
        // TIDAK ada garis selebar halaman di bawah kop — satu-satunya
        // garis kop adalah garis di dalam blok teks kiri (lihat
        // _blokTeksKop), sesuai dokumen asli.
      ],
    );
  }

  /// QR code SJJ dengan koreksi error TINGGI dan logo Ditlantas kecil
  /// di dalam lencana putih BULAT (lingkaran) di tengahnya — tetap
  /// terbaca pemindai walau bagian tengah tertutup logo, seperti
  /// barcode instansi pada umumnya.
  ///
  /// QR dibungkus kotak putih sebesar [ukuranKotakQr]: bantalan putih
  /// di keempat sisi adalah quiet zone wajib QR sekaligus penutup
  /// watermark di belakangnya, jadi tidak ada sisi QR yang menempel
  /// atau terpotong tepi layout.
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
    final logo = aset?.logoDitlantas;
    final pw.Widget isi = logo == null
        ? qr
        : pw.SizedBox(
            width: ukuranQr,
            height: ukuranQr,
            child: pw.Stack(
              alignment: pw.Alignment.center,
              children: [
                qr,
                // Lencana bulat: lingkaran putih + logo Ditlantas
                // di tengahnya (logo diperkecil di dalam lingkaran
                // agar sayap lambangnya tidak menyentuh tepi bulat).
                pw.Container(
                  width: ukuranLencanaQr,
                  height: ukuranLencanaQr,
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.white,
                    shape: pw.BoxShape.circle,
                  ),
                  alignment: pw.Alignment.center,
                  padding: const pw.EdgeInsets.all(2.8),
                  child: pw.Image(
                    pw.MemoryImage(logo),
                    fit: pw.BoxFit.contain,
                  ),
                ),
              ],
            ),
          );
    return pw.Container(
      width: ukuranKotakQr,
      height: ukuranKotakQr,
      color: PdfColors.white,
      padding: const pw.EdgeInsets.all(bantalanQr),
      child: isi,
    );
  }

  pw.Widget _barisData(String label, String nilai, pw.TextStyle gayaNilai) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 16),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 148,
            child: pw.Text(label, style: const pw.TextStyle(fontSize: 10.5)),
          ),
          pw.Text(': ', style: const pw.TextStyle(fontSize: 10.5)),
          pw.Expanded(child: pw.Text(nilai, style: gayaNilai)),
        ],
      ),
    );
  }

  pw.Widget _itemHuruf(String huruf, String teks) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 16),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 15,
            child: pw.Text('$huruf.', style: const pw.TextStyle(fontSize: 10.5)),
          ),
          pw.Expanded(
            child: pw.Text(
              teks,
              style: const pw.TextStyle(fontSize: 10.5),
              textAlign: pw.TextAlign.justify,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _barisKeperluan(pw.TextStyle tebal) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 16),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 15,
            child: pw.Text('a.', style: const pw.TextStyle(fontSize: 10.5)),
          ),
          pw.SizedBox(
            width: 76,
            child: pw.Text('Keperluan', style: const pw.TextStyle(fontSize: 10.5)),
          ),
          pw.Text(': ', style: const pw.TextStyle(fontSize: 10.5)),
          pw.Expanded(
            child: pw.Text(
              'Pengurusan surat-surat kendaraan bermotor.',
              style: tebal,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _catatan() {
    const gaya = pw.TextStyle(fontSize: 8.5, color: _merah);
    pw.Widget item(String huruf, String teks) => pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(width: 13, child: pw.Text('$huruf.', style: gaya)),
            pw.Expanded(
              child: pw.Text(teks, style: gaya, textAlign: pw.TextAlign.justify),
            ),
          ],
        );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Catatan :',
          style: pw.TextStyle(
            fontSize: 8.5,
            color: _merah,
            fontWeight: pw.FontWeight.bold,
            decoration: pw.TextDecoration.underline,
          ),
        ),
        item('a', 'Fotocopy STNK dan BPKB terlampir disurat keterangan.'),
        item('b', 'Surat keterangan ini tidak sebagai pengganti STNK.'),
        item(
          'c',
          'Surat keterangan ini berlaku sesuai dengan peraturan '
          'perundang-undangan yang berlaku.',
        ),
      ],
    );
  }

  pw.Widget _blokTandaTangan(
    Surat surat,
    Pengaturan pengaturan,
    pw.TextStyle tebalKecil,
    AsetDokumen? aset,
  ) {
    pw.Widget baris(String label, String nilai) => pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 92,
              child: pw.Text(label, style: const pw.TextStyle(fontSize: 10.5)),
            ),
            pw.Text(': ', style: const pw.TextStyle(fontSize: 10.5)),
            pw.Expanded(
              child: pw.Text(nilai, style: const pw.TextStyle(fontSize: 10.5)),
            ),
          ],
        );

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        baris('Dikeluarkan di', pengaturan.kota),
        baris('pada tanggal', formatTanggalPanjang(surat.tanggalTerbit)),
        pw.SizedBox(height: 4),
        pw.Text(
          pengaturan.anBaris,
          style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          pengaturan.jabatan,
          style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        _capDanTtd(aset),
        pw.SizedBox(height: 6),
        pw.Text(
          pengaturan.namaPenandatangan,
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
            decoration: pw.TextDecoration.underline,
          ),
        ),
        pw.Text(pengaturan.pangkatNrp, style: tebalKecil),
      ],
    );
  }

  /// Tumpukan tanda tangan + cap (stempel) seperti dokumen resmi
  /// pada umumnya: ttd digambar dulu, lalu cap — sedikit miring —
  /// menumpang DI ATAS badan kiri ttd (tumpang tindih ±30 pt).
  /// Tumpang tindih dibuat cukup dalam agar urutan cap-di-atas-ttd
  /// terbaca jelas: garis-garis cap yang tipis memotong goresan ttd
  /// di banyak titik; bila cap hanya menyentuh tepi ttd, goresan
  /// ttd yang tebal membuat hasilnya tampak seperti ttd di atas cap.
  /// Bila gambar aset tidak ada, jatuh ke stempel teks + keterangan.
  pw.Widget _capDanTtd(AsetDokumen? aset) {
    final cap = aset?.logoCap;
    final ttd = aset?.ttd;
    if (cap == null && ttd == null) {
      return pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          _stempelTeks(),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Text(
              '( ditandatangani )',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontStyle: pw.FontStyle.italic,
                color: const PdfColor.fromInt(0xff666666),
              ),
            ),
          ),
        ],
      );
    }
    return pw.SizedBox(
      width: 190,
      height: 96,
      child: pw.Stack(
        children: [
          // Tanda tangan dulu (lapisan bawah).
          if (ttd != null)
            pw.Positioned(
              left: 74,
              top: 10,
              child: pw.Image(
                pw.MemoryImage(ttd),
                width: 118,
                height: 84,
                fit: pw.BoxFit.contain,
              ),
            ),
          // Cap terakhir (lapisan atas), menumpang di badan kiri
          // tanda tangan.
          if (cap != null)
            pw.Positioned(
              left: 26,
              top: 6,
              child: pw.Transform.rotate(
                angle: -0.05,
                child: pw.Image(
                  pw.MemoryImage(cap),
                  width: 90,
                  height: 90,
                  fit: pw.BoxFit.contain,
                ),
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _stempelTeks() {
    const gayaKecil = pw.TextStyle(fontSize: 5.2, color: _ungu);
    return pw.Container(
      width: 88,
      height: 88,
      decoration: pw.BoxDecoration(
        shape: pw.BoxShape.circle,
        border: pw.Border.all(color: _ungu, width: 1.6),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text('POLDA DAERAH', style: gayaKecil),
          pw.Text('SUMATERA UTARA', style: gayaKecil),
          pw.SizedBox(height: 2),
          pw.Text(
            'DIREKTUR',
            style: pw.TextStyle(
              fontSize: 10,
              color: _ungu,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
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
