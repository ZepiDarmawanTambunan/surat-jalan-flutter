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
      nomorManual: manual ? draft.nomorManual?.trim() : null,
      tanggalTerbit: sekarang,
      nama: draft.nama,
      pekerjaan: draft.pekerjaan,
      alamat: draft.alamat,
      noKtp: draft.noKtp,
      nomorPolisi: draft.nomorPolisi,
      merekKendaraan: draft.merekKendaraan,
      jenisKendaraan: draft.jenisKendaraan,
      nomorRangka: draft.nomorRangka,
      nomorMesin: draft.nomorMesin,
      warna: draft.warna,
      atasNamaKendaraan: draft.atasNamaKendaraan,
      alamatKendaraan: draft.alamatKendaraan,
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
      nama: asal.nama,
      pekerjaan: asal.pekerjaan,
      alamat: asal.alamat,
      noKtp: asal.noKtp,
      nomorPolisi: asal.nomorPolisi,
      merekKendaraan: asal.merekKendaraan,
      jenisKendaraan: asal.jenisKendaraan,
      nomorRangka: asal.nomorRangka,
      nomorMesin: asal.nomorMesin,
      warna: asal.warna,
      atasNamaKendaraan: asal.atasNamaKendaraan,
      alamatKendaraan: asal.alamatKendaraan,
      createdAt: sekarang,
      updatedAt: sekarang,
    );
    return _datasource.insert(baru);
  }

  Future<void> hapusSurat(int id) => _datasource.delete(id);
}
