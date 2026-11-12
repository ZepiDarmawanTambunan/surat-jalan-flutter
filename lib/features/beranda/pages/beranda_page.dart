import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/retro_theme.dart';
import '../../../core/utils/format_id.dart';
import '../../../widgets/kartu_kertas.dart';
import '../../../widgets/menu_aplikasi.dart';
import '../../arsip/bloc/arsip_bloc.dart';
import '../../surat/bloc/buat_surat_bloc.dart';

/// Beranda ringkas ala prototipe: fungsi utama satu kalimat,
/// alur 4 langkah frasa pendek, kartu nomor berikutnya & tanggal.
class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key, required this.onNavigasi});

  /// Berpindah menu tujuan.
  final ValueChanged<MenuAplikasi> onNavigasi;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/app_logo/logo_aplikasi.png',
                    width: 64,
                    height: 64,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.directions_car, size: 56),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SURAT KETERANGAN',
                          style:
                              gayaMono(ukuran: 12, warna: RetroWarna.merahBata),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Buat surat keterangan, unduh jadi PDF, '
                          'tersimpan di arsip. Otomatis.',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _kartuNomor(context),
              const SizedBox(height: 24),
              Text(
                'ALUR',
                style: gayaMono(ukuran: 12, warna: RetroWarna.merahBata),
              ),
              const SizedBox(height: 10),
              _langkah(
                context,
                nomor: '01',
                judul: 'Isi Data',
                frasa: 'Pemohon + kendaraan a–h',
                onTap: () => onNavigasi(MenuAplikasi.buatSurat),
              ),
              _langkah(
                context,
                nomor: '02',
                judul: 'Pilih SJJ / SIJ',
                frasa: 'SJJ barcode • SIJ tanpa barcode',
                onTap: () => onNavigasi(MenuAplikasi.buatSurat),
              ),
              _langkah(
                context,
                nomor: '03',
                judul: 'Pratinjau & Unduh',
                frasa: 'PDF A4 satu halaman',
                onTap: () => onNavigasi(MenuAplikasi.buatSurat),
              ),
              _langkah(
                context,
                nomor: '04',
                judul: 'Masuk Arsip',
                frasa: 'Cari • unduh ulang • ajukan ulang',
                onTap: () => onNavigasi(MenuAplikasi.arsip),
              ),
              const SizedBox(height: 8),
              _kartuArsip(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuNomor(BuildContext context) {
    final hariIni = WaktuJakarta.now();
    return BlocBuilder<BuatSuratBloc, BuatSuratState>(
      builder: (context, state) {
        final blokNomor = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('NOMOR BERIKUTNYA', style: gayaMono(ukuran: 11)),
            const SizedBox(height: 4),
            Text(
              'Nomor: ${state.nomorBerikutnyaTampil}',
              style: gayaMono(ukuran: 15, berat: FontWeight.w700),
            ),
          ],
        );
        final blokTanggal = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HARI INI', style: gayaMono(ukuran: 11)),
            const SizedBox(height: 4),
            Text(
              formatTanggalPanjang(hariIni),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        );
        return KartuKertas(
          isi: RetroWarna.kuningLembut,
          // Responsif: di kartu sempit (HP) nomor & tanggal ditumpuk
          // ke bawah; di kartu lebar berdampingan seperti biasa.
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    blokNomor,
                    const SizedBox(height: 10),
                    blokTanggal,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: blokNomor),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('HARI INI', style: gayaMono(ukuran: 11)),
                      const SizedBox(height: 4),
                      Text(
                        formatTanggalPanjang(hariIni),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _langkah(
    BuildContext context, {
    required String nomor,
    required String judul,
    required String frasa,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KartuKertas(
        offset: 3,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(
          children: [
            CapLabel(teks: nomor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    frasa,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _kartuArsip(BuildContext context) {
    return BlocBuilder<ArsipBloc, ArsipState>(
      builder: (context, state) {
        return KartuKertas(
          onTap: () => onNavigasi(MenuAplikasi.arsip),
          child: Row(
            children: [
              const Icon(Icons.folder_outlined, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Arsip: ${state.semua.length} surat tersimpan',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        );
      },
    );
  }
}
