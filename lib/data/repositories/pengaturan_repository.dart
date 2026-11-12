import '../datasources/pengaturan_local_datasource.dart';
import '../models/pengaturan.dart';

/// Repository pengaturan penandatangan (key-value di SQLite).
class PengaturanRepository {
  PengaturanRepository(this._datasource);

  final PengaturanLocalDatasource _datasource;

  Future<Pengaturan> ambil() async =>
      Pengaturan.fromKeyValue(await _datasource.getAll());

  Future<void> simpan(Pengaturan pengaturan) =>
      _datasource.setAll(pengaturan.toKeyValue());

  /// Menyimpan HANYA baris kop surat (nama daerah & alamat kantor);
  /// nilai penandatangan tidak disentuh. Khusus superadmin (dijaga di
  /// lapisan Bloc).
  Future<void> simpanKop({
    required String namaDaerah,
    required String alamatKantor,
  }) =>
      _datasource.setAll({
        Pengaturan.kunciNamaDaerah: namaDaerah,
        Pengaturan.kunciAlamatKantor: alamatKantor,
      });

  /// Menyimpan HANYA blok penandatangan (nama, pangkat/NRP, jabatan,
  /// baris a.n., kota); nilai kop tidak disentuh. Boleh dilakukan admin
  /// maupun superadmin.
  Future<void> simpanPenandatangan({
    required String namaPenandatangan,
    required String pangkatNrp,
    required String jabatan,
    required String anBaris,
    required String kota,
  }) =>
      _datasource.setAll({
        Pengaturan.kunciNamaPenandatangan: namaPenandatangan,
        Pengaturan.kunciPangkatNrp: pangkatNrp,
        Pengaturan.kunciJabatan: jabatan,
        Pengaturan.kunciAnBaris: anBaris,
        Pengaturan.kunciKota: kota,
      });

  /// Akses key-value bebas (sesi login, path aset unggahan).
  Future<String?> ambilNilai(String kunci) => _datasource.getNilai(kunci);

  Future<void> simpanNilai(String kunci, String nilai) =>
      _datasource.setNilai(kunci, nilai);

  Future<void> hapusNilai(String kunci) => _datasource.hapusNilai(kunci);
}
