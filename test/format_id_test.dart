import 'package:flutter_test/flutter_test.dart';
import 'package:surat_jalan/core/utils/format_id.dart';

void main() {
  group('keRomawi', () {
    test('bulan 1..12', () {
      expect(keRomawi(1), 'I');
      expect(keRomawi(4), 'IV');
      expect(keRomawi(9), 'IX');
      expect(keRomawi(11), 'XI');
      expect(keRomawi(12), 'XII');
    });

    test('menolak angka di luar jangkauan', () {
      expect(() => keRomawi(0), throwsArgumentError);
    });
  });

  group('formatNomorSurat', () {
    test('format / 001 / XI / 2026 / LANTAS', () {
      final hasil = formatNomorSurat(
        nomorUrut: 1,
        tanggalTerbit: DateTime(2026, 11, 12),
      );
      expect(hasil, '/ 001 / XI / 2026 / LANTAS');
    });

    test('nomor urut selalu 3 digit', () {
      final hasil = formatNomorSurat(
        nomorUrut: 42,
        tanggalTerbit: DateTime(2026, 1, 5),
      );
      expect(hasil, '/ 042 / I / 2026 / LANTAS');
    });
  });

  group('format tanggal Indonesia', () {
    test('tanggal panjang', () {
      expect(formatTanggalPanjang(DateTime(2026, 11, 11)), '11 November 2026');
      expect(formatTanggalPanjang(DateTime(2026, 3, 2)), '2 Maret 2026');
    });

    test('bulan tahun untuk grup arsip', () {
      expect(formatBulanTahun(DateTime(2026, 11, 1)), 'November 2026');
    });
  });

  group('WaktuJakarta', () {
    test('selalu UTC+7 dari waktu universal sekarang', () {
      final jakarta = WaktuJakarta.now();
      final utc = DateTime.now().toUtc();
      final selisihMenit = jakarta.difference(utc).inMinutes;
      // Tepat 420 menit (7 jam), toleransi kecil untuk jeda antar pemanggilan.
      expect(selisihMenit, closeTo(420, 2));
    });
  });
}
