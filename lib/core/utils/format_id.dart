/// Utilitas format Indonesia: waktu Asia/Jakarta, angka Romawi,
/// dan format nomor surat.
library;

/// Jam dinding Asia/Jakarta (UTC+7) tanpa bergantung zona waktu perangkat.
class WaktuJakarta {
  static DateTime now() =>
      DateTime.now().toUtc().add(const Duration(hours: 7));
}

const List<String> namaBulanId = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Mengubah angka 1..3999 menjadi angka Romawi (untuk bulan cukup 1..12).
String keRomawi(int angka) {
  if (angka <= 0 || angka > 3999) {
    throw ArgumentError('Angka Romawi hanya untuk 1..3999: $angka');
  }
  const tabel = <(int, String)>[
    (1000, 'M'),
    (900, 'CM'),
    (500, 'D'),
    (400, 'CD'),
    (100, 'C'),
    (90, 'XC'),
    (50, 'L'),
    (40, 'XL'),
    (10, 'X'),
    (9, 'IX'),
    (5, 'V'),
    (4, 'IV'),
    (1, 'I'),
  ];
  final hasil = StringBuffer();
  var sisa = angka;
  for (final (nilai, simbol) in tabel) {
    while (sisa >= nilai) {
      hasil.write(simbol);
      sisa -= nilai;
    }
  }
  return hasil.toString();
}

/// "11 November 2026"
String formatTanggalPanjang(DateTime tanggal) =>
    '${tanggal.day} ${namaBulanId[tanggal.month - 1]} ${tanggal.year}';

/// "November 2026" — untuk judul grup arsip.
String formatBulanTahun(DateTime tanggal) =>
    '${namaBulanId[tanggal.month - 1]} ${tanggal.year}';

/// Nomor surat tampil: / 001 / XI / 2026 / LANTAS
String formatNomorSurat({
  required int nomorUrut,
  required DateTime tanggalTerbit,
}) {
  final urut = nomorUrut.toString().padLeft(3, '0');
  final romawi = keRomawi(tanggalTerbit.month);
  return '/ $urut / $romawi / ${tanggalTerbit.year} / LANTAS';
}
