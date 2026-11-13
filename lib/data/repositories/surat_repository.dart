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
