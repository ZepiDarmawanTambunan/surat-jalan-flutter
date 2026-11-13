import '../../core/utils/format_id.dart';
import '../datasources/surat_local_datasource.dart';
import '../models/surat.dart';

/// Draft isian formulir sebelum nomor & tanggal ditetapkan.
class SuratDraft {
  const SuratDraft({
    required this.varian,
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
    this.modeNomor = ModeNomor.otomatis,
    this.nomorManual,
  });

  final VarianSurat varian;

  /// Mode penomoran: otomatis atau manual (nomor diketik bebas).
  final ModeNomor modeNomor;

  /// Teks nomor lengkap untuk mode manual.
  final String? nomorManual;
  final String nama;
  final String pekerjaan;
  final String alamat;
  final String noKtp;
  final String nomorPolisi;
  final String merekKendaraan;
  final String jenisKendaraan;
  final String nomorRangka;
  final String nomorMesin;
  final String warna;
  final String atasNamaKendaraan;
  final String alamatKendaraan;
}

/// Menormalkan teks isian surat: pangkas spasi tepi dan jadikan
/// HURUF BESAR SEMUA — data pada surat keterangan resmi memang
/// selalu kapital (mengikuti dokumen aslinya), jadi semua isian
/// disimpan dalam bentuk kapital apa pun cara mengetiknya.
String _kapital(String teks) => teks.trim().toUpperCase();

/// Batas panjang isian surat (karakter). Jauh di atas kebutuhan
/// data asli, tetapi mencegah data ekstrem yang tidak bisa
/// dirender menjadi PDF: muatan QR varian SJJ (nomor + nama +
/// nomor polisi) berkapasitas terbatas — nama ±2000 karakter
/// terbukti membuat pembuatan PDF melempar InputTooLongException
/// sehingga suratnya tersimpan di arsip tetapi tidak pernah bisa
/// dicetak. Batas-batas ini menjaga total muatan QR selalu jauh
/// di bawah kapasitasnya.
abstract final class BatasIsian {
  static const int nama = 150;
  static const int pekerjaan = 100;
  static const int alamat = 255;
  static const int noKtp = 50;
  static const int nomorPolisi = 30;
  static const int merekKendaraan = 100;
  static const int jenisKendaraan = 100;
  static const int nomorRangka = 60;
  static const int nomorMesin = 60;
  static const int warna = 50;
  static const int atasNamaKendaraan = 150;
  static const int alamatKendaraan = 255;
  static const int nomorManual = 150;
}

/// Melempar [ArgumentError] bila [nilai] melebihi [maks] karakter.
void _periksaPanjang(String label, String nilai, int maks) {
  if (nilai.length > maks) {
    throw ArgumentError(
      'Isian $label terlalu panjang (maksimal $maks karakter).',
    );
  }
}

/// Repository arsip surat: penomoran otomatis, pembuatan, pengajuan ulang.
class SuratRepository {
  SuratRepository(this._datasource);

  final SuratLocalDatasource _datasource;

  Future<List<Surat>> semuaSurat() => _datasource.getAll();

  Future<Surat?> suratById(int id) => _datasource.getById(id);

  /// Nomor urut yang akan dipakai surat berikutnya pada [tahun].
  Future<int> nomorBerikutnya(int tahun) async =>
      (await _datasource.maxNomorUrut(tahun)) + 1;

  /// Membuat surat baru dari draft dan menyimpannya di arsip.
  ///
  /// Mode otomatis: nomor urut berikutnya untuk tahun ini.
  /// Mode manual: nomor tampil dari teks yang diketik (dipakai apa adanya)
  /// dan TIDAK memakan nomor urut otomatis (nomorUrut disimpan 0).
  /// Tanggal terbit selalu hari ini (Asia/Jakarta).
  Future<Surat> buatSurat(SuratDraft draft) async {
    // Penjaga di lapisan repository (formulir sudah memeriksa, tapi
    // data tidak boleh bisa tersimpan tidak valid lewat jalur lain):
    // nama wajib terisi, dan mode manual wajib menyertakan nomor.
    if (draft.nama.trim().isEmpty) {
      throw ArgumentError('Nama pemohon wajib diisi.');
    }
    if (draft.modeNomor == ModeNomor.manual &&
        (draft.nomorManual ?? '').trim().isEmpty) {
      throw ArgumentError('Nomor surat manual wajib diisi.');
    }
    _periksaPanjang('nama', draft.nama, BatasIsian.nama);
    _periksaPanjang('pekerjaan', draft.pekerjaan, BatasIsian.pekerjaan);
    _periksaPanjang('alamat', draft.alamat, BatasIsian.alamat);
    _periksaPanjang('No. KTP', draft.noKtp, BatasIsian.noKtp);
    _periksaPanjang(
        'nomor polisi', draft.nomorPolisi, BatasIsian.nomorPolisi);
    _periksaPanjang(
        'merek kendaraan', draft.merekKendaraan, BatasIsian.merekKendaraan);
    _periksaPanjang(
        'jenis kendaraan', draft.jenisKendaraan, BatasIsian.jenisKendaraan);
    _periksaPanjang(
        'nomor rangka', draft.nomorRangka, BatasIsian.nomorRangka);
    _periksaPanjang('nomor mesin', draft.nomorMesin, BatasIsian.nomorMesin);
    _periksaPanjang('warna', draft.warna, BatasIsian.warna);
    _periksaPanjang('atas nama kendaraan', draft.atasNamaKendaraan,
        BatasIsian.atasNamaKendaraan);
    _periksaPanjang('alamat kendaraan', draft.alamatKendaraan,
        BatasIsian.alamatKendaraan);
    if (draft.nomorManual != null) {
      _periksaPanjang(
          'nomor manual', draft.nomorManual!, BatasIsian.nomorManual);
    }
    final sekarang = WaktuJakarta.now();
    final manual = draft.modeNomor == ModeNomor.manual;
    final nomor = manual ? 0 : await nomorBerikutnya(sekarang.year);
    final surat = Surat(
      varian: draft.varian,
      nomorUrut: nomor,
      modeNomor: draft.modeNomor,
      nomorManual: manual ? _kapital(draft.nomorManual ?? '') : null,
      tanggalTerbit: sekarang,
      nama: _kapital(draft.nama),
      pekerjaan: _kapital(draft.pekerjaan),
      alamat: _kapital(draft.alamat),
      noKtp: _kapital(draft.noKtp),
      nomorPolisi: _kapital(draft.nomorPolisi),
      merekKendaraan: _kapital(draft.merekKendaraan),
      jenisKendaraan: _kapital(draft.jenisKendaraan),
      nomorRangka: _kapital(draft.nomorRangka),
      nomorMesin: _kapital(draft.nomorMesin),
      warna: _kapital(draft.warna),
      atasNamaKendaraan: _kapital(draft.atasNamaKendaraan),
      alamatKendaraan: _kapital(draft.alamatKendaraan),
      createdAt: sekarang,
      updatedAt: sekarang,
    );
    return _datasource.insert(surat);
  }

  /// Mengajukan ulang surat lama: salinan data dengan nomor OTOMATIS
  /// terbaru (selalu mode otomatis) dan tanggal terbit hari ini.
  Future<Surat> ajukanUlang(int id) async {
    final asal = await _datasource.getById(id);
    if (asal == null) {
      throw StateError('Surat dengan id $id tidak ditemukan.');
    }
    // Data lama (mis. dari cadangan impor) bisa saja melebihi batas
    // isian saat ini; salinannya pun harus bisa dirender, jadi
    // periksa dengan batas yang sama seperti surat baru.
    _periksaPanjang('nama', asal.nama, BatasIsian.nama);
    _periksaPanjang('pekerjaan', asal.pekerjaan, BatasIsian.pekerjaan);
    _periksaPanjang('alamat', asal.alamat, BatasIsian.alamat);
    _periksaPanjang('No. KTP', asal.noKtp, BatasIsian.noKtp);
    _periksaPanjang(
        'nomor polisi', asal.nomorPolisi, BatasIsian.nomorPolisi);
    _periksaPanjang(
        'merek kendaraan', asal.merekKendaraan, BatasIsian.merekKendaraan);
    _periksaPanjang(
        'jenis kendaraan', asal.jenisKendaraan, BatasIsian.jenisKendaraan);
    _periksaPanjang(
        'nomor rangka', asal.nomorRangka, BatasIsian.nomorRangka);
    _periksaPanjang('nomor mesin', asal.nomorMesin, BatasIsian.nomorMesin);
    _periksaPanjang('warna', asal.warna, BatasIsian.warna);
    _periksaPanjang('atas nama kendaraan', asal.atasNamaKendaraan,
        BatasIsian.atasNamaKendaraan);
    _periksaPanjang('alamat kendaraan', asal.alamatKendaraan,
        BatasIsian.alamatKendaraan);
    final sekarang = WaktuJakarta.now();
    final nomor = await nomorBerikutnya(sekarang.year);
    final baru = Surat(
      varian: asal.varian,
      nomorUrut: nomor,
      modeNomor: ModeNomor.otomatis,
      tanggalTerbit: sekarang,
      nama: _kapital(asal.nama),
      pekerjaan: _kapital(asal.pekerjaan),
      alamat: _kapital(asal.alamat),
      noKtp: _kapital(asal.noKtp),
      nomorPolisi: _kapital(asal.nomorPolisi),
      merekKendaraan: _kapital(asal.merekKendaraan),
      jenisKendaraan: _kapital(asal.jenisKendaraan),
      nomorRangka: _kapital(asal.nomorRangka),
      nomorMesin: _kapital(asal.nomorMesin),
      warna: _kapital(asal.warna),
      atasNamaKendaraan: _kapital(asal.atasNamaKendaraan),
      alamatKendaraan: _kapital(asal.alamatKendaraan),
      createdAt: sekarang,
      updatedAt: sekarang,
    );
    return _datasource.insert(baru);
  }

  Future<void> hapusSurat(int id) => _datasource.delete(id);
}
