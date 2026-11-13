import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:surat_jalan/core/utils/format_id.dart';
import 'package:surat_jalan/data/datasources/pengaturan_local_datasource.dart';
import 'package:surat_jalan/data/datasources/surat_local_datasource.dart';
import 'package:surat_jalan/data/models/pengaturan.dart';
import 'package:surat_jalan/data/models/surat.dart';
import 'package:surat_jalan/data/repositories/pengaturan_repository.dart';
import 'package:surat_jalan/data/repositories/surat_repository.dart';

import 'helpers/test_database.dart';

void main() {
  late Database db;
  late SuratRepository repository;

  const draftContoh = SuratDraft(
    varian: VarianSurat.sjj,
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

  setUp(() async {
    db = await buatDbUji();
    repository = SuratRepository(
      SuratLocalDatasource(databaseProvider: () async => db),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('buatSurat memberi nomor berurutan mulai 1 dan tanggal hari ini',
      () async {
    final pertama = await repository.buatSurat(draftContoh);
    final kedua = await repository.buatSurat(draftContoh);
    final hariIni = WaktuJakarta.now();

    expect(pertama.nomorUrut, 1);
    expect(kedua.nomorUrut, 2);
    expect(pertama.id, isNotNull);
    expect(pertama.tanggalTerbit.year, hariIni.year);
    expect(pertama.tanggalTerbit.month, hariIni.month);
    expect(pertama.tanggalTerbit.day, hariIni.day);
    expect(pertama.nomorTampil,
        '/ 001 / ${keRomawi(hariIni.month)} / ${hariIni.year} / LANTAS');
    expect(await repository.nomorBerikutnya(hariIni.year), 3);
  });

  test('ajukanUlang menyalin data dengan nomor terbaru & tanggal hari ini',
      () async {
    final asal = await repository.buatSurat(draftContoh);
    final salinan = await repository.ajukanUlang(asal.id!);
    final hariIni = WaktuJakarta.now();

    expect(salinan.id, isNot(asal.id));
    expect(salinan.nomorUrut, asal.nomorUrut + 1);
    expect(salinan.tanggalTerbit.day, hariIni.day);
    expect(salinan.nama, asal.nama);
    expect(salinan.nomorPolisi, asal.nomorPolisi);
    expect(salinan.nomorRangka, asal.nomorRangka);

    final semua = await repository.semuaSurat();
    expect(semua.length, 2);
  });

  test('teksPencarian menemukan surat dari potongan alamat "mangga"',
      () async {
    final surat = await repository.buatSurat(draftContoh);
    expect(surat.teksPencarian.contains('mangga'), isTrue);
    expect(surat.teksPencarian.contains('bk 1234 yq'), isTrue);
    expect(surat.teksPencarian.contains('budi santoso'), isTrue);
  });

  test('hapusSurat menghilangkan baris dari arsip', () async {
    final surat = await repository.buatSurat(draftContoh);
    await repository.hapusSurat(surat.id!);
    expect(await repository.semuaSurat(), isEmpty);
    expect(await repository.suratById(surat.id!), isNull);
  });

  test('buatSurat mode manual memakai nomor ketikan & tidak memakan urut',
      () async {
    const draftManual = SuratDraft(
      varian: VarianSurat.sij,
      nama: 'SITI AMINAH',
      modeNomor: ModeNomor.manual,
      nomorManual: '/ 1025 / XI / 2026 / LANTAS',
    );
    final manual = await repository.buatSurat(draftManual);
    expect(manual.modeNomor, ModeNomor.manual);
    expect(manual.nomorUrut, 0);
    expect(manual.nomorTampil, '/ 1025 / XI / 2026 / LANTAS');

    // Nomor urut otomatis tidak terpengaruh surat manual.
    final otomatis = await repository.buatSurat(draftContoh);
    expect(otomatis.nomorUrut, 1);
    final tahun = WaktuJakarta.now().year;
    expect(await repository.nomorBerikutnya(tahun), 2);
  });

  test('ajukanUlang surat manual menghasilkan surat otomatis bernomor urut',
      () async {
    const draftManual = SuratDraft(
      varian: VarianSurat.sjj,
      nama: 'SITI AMINAH',
      nomorPolisi: 'BK 7 XY',
      modeNomor: ModeNomor.manual,
      nomorManual: 'CUSTOM-99',
    );
    final asal = await repository.buatSurat(draftManual);
    final salinan = await repository.ajukanUlang(asal.id!);
    expect(salinan.modeNomor, ModeNomor.otomatis);
    expect(salinan.nomorUrut, 1);
    expect(salinan.nomorTampil, isNot('CUSTOM-99'));
    expect(salinan.nama, 'SITI AMINAH');
  });

  test('buatSurat menyimpan semua isian sebagai HURUF BESAR', () async {
    const draftKecil = SuratDraft(
      varian: VarianSurat.sij,
      nama: 'Yang Ping Ping',
      pekerjaan: 'Wiraswasta',
      alamat: 'Jl. Setia Luhur No. 75, Medan',
      noKtp: '1271161108880002',
      nomorPolisi: 'bk 1517 xe',
      merekKendaraan: 'Toyota / Kijang Innova',
      jenisKendaraan: 'Mobil Penumpang',
      nomorRangka: 'mhfxr42g3e0030594',
      nomorMesin: '2kdu652336',
      warna: 'Putih',
      atasNamaKendaraan: 'Khaidar',
      alamatKendaraan: 'Jl. Setia Luhur No. 75, Medan',
    );
    final surat = await repository.buatSurat(draftKecil);
    expect(surat.nama, 'YANG PING PING');
    expect(surat.pekerjaan, 'WIRASWASTA');
    expect(surat.alamat, 'JL. SETIA LUHUR NO. 75, MEDAN');
    expect(surat.nomorPolisi, 'BK 1517 XE');
    expect(surat.merekKendaraan, 'TOYOTA / KIJANG INNOVA');
    expect(surat.jenisKendaraan, 'MOBIL PENUMPANG');
    expect(surat.nomorRangka, 'MHFXR42G3E0030594');
    expect(surat.nomorMesin, '2KDU652336');
    expect(surat.warna, 'PUTIH');
    expect(surat.atasNamaKendaraan, 'KHAIDAR');
    // Yang terbaca kembali dari arsip pun kapital.
    final tersimpan = await repository.suratById(surat.id!);
    expect(tersimpan?.nama, 'YANG PING PING');
    expect(tersimpan?.alamat, 'JL. SETIA LUHUR NO. 75, MEDAN');
  });

  test('buatSurat manual: nomor ketikan ikut dijadikan huruf besar',
      () async {
    const draftManualKecil = SuratDraft(
      varian: VarianSurat.sij,
      modeNomor: ModeNomor.manual,
      nomorManual: '/ 1025 / xi / 2026 / lantas',
      nama: 'siti aminah',
    );
    final surat = await repository.buatSurat(draftManualKecil);
    expect(surat.nomorTampil, '/ 1025 / XI / 2026 / LANTAS');
    expect(surat.nama, 'SITI AMINAH');
  });

  test('ajukanUlang menormalkan data lama yang belum kapital', () async {
    // Sisipkan langsung lewat datasource (meniru data lama dari
    // sebelum aturan huruf besar berlaku).
    final datasource = SuratLocalDatasource(
      databaseProvider: () async => db,
    );
    final lama = await datasource.insert(
      Surat(
        varian: VarianSurat.sjj,
        nomorUrut: 5,
        tanggalTerbit: DateTime(2025, 5, 20),
        nama: 'budi lama',
        nomorPolisi: 'bk 1 a',
        createdAt: DateTime(2025, 5, 20),
        updatedAt: DateTime(2025, 5, 20),
      ),
    );
    final salinan = await repository.ajukanUlang(lama.id!);
    expect(salinan.nama, 'BUDI LAMA');
    expect(salinan.nomorPolisi, 'BK 1 A');
  });

  test('pengaturan tersimpan dan terbaca kembali; bawaan bila kosong',
      () async {
    final repoPengaturan = PengaturanRepository(
      PengaturanLocalDatasource(databaseProvider: () async => db),
    );

    final bawaan = await repoPengaturan.ambil();
    expect(bawaan.namaPenandatangan, Pengaturan.defaultNamaPenandatangan);
    expect(bawaan.kota, 'Medan');

    await repoPengaturan.simpan(
      bawaan.copyWith(namaPenandatangan: 'NAMA BARU, S.H.', kota: 'Medan'),
    );
    final tersimpan = await repoPengaturan.ambil();
    expect(tersimpan.namaPenandatangan, 'NAMA BARU, S.H.');
    expect(tersimpan.pangkatNrp, Pengaturan.defaultPangkatNrp);
  });

  group('batas panjang isian (audit ronde 2)', () {
    SuratDraft draftDengan({
      String? nama,
      String? nomorPolisi,
      String? nomorManual,
    }) =>
        SuratDraft(
          varian: VarianSurat.sjj,
          nama: nama ?? 'BUDI',
          nomorPolisi: nomorPolisi ?? 'BK 1 A',
          modeNomor:
              nomorManual != null ? ModeNomor.manual : ModeNomor.otomatis,
          nomorManual: nomorManual,
        );

    test('nama tepat di batas diterima, satu karakter di atasnya ditolak',
        () async {
      final ok = await repository.buatSurat(
        draftDengan(nama: 'A' * BatasIsian.nama),
      );
      expect(ok.nama.length, BatasIsian.nama);
      await expectLater(
        repository.buatSurat(draftDengan(nama: 'A' * (BatasIsian.nama + 1))),
        throwsArgumentError,
      );
    });

    test('nomor polisi & nomor manual di atas batas ditolak', () async {
      await expectLater(
        repository.buatSurat(draftDengan(
            nomorPolisi: 'B' * (BatasIsian.nomorPolisi + 1))),
        throwsArgumentError,
      );
      await expectLater(
        repository.buatSurat(
            draftDengan(nomorManual: 'C' * (BatasIsian.nomorManual + 1))),
        throwsArgumentError,
      );
    });

    test('ajukanUlang menolak surat lama yang isianya melebihi batas',
        () async {
      // Sisipkan langsung lewat datasource (meniru data warisan /
      // hasil impor yang belum mengenal batas ini).
      final datasource = SuratLocalDatasource(
        databaseProvider: () async => db,
      );
      final lama = await datasource.insert(Surat(
        varian: VarianSurat.sjj,
        nomorUrut: 7,
        tanggalTerbit: DateTime(2025, 5, 1),
        nama: 'A' * (BatasIsian.nama + 50),
        createdAt: DateTime(2025, 5, 1),
        updatedAt: DateTime(2025, 5, 1),
      ));
      await expectLater(
        repository.ajukanUlang(lama.id!),
        throwsArgumentError,
      );
    });
  });
}
