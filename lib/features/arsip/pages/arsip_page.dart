import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../../core/utils/format_id.dart';
import '../../../data/models/surat.dart';
import '../../../data/repositories/pengaturan_repository.dart';
import '../../../data/services/aset_service.dart';
import '../../../data/services/pdf_service.dart';
import '../../surat/pages/pratinjau_surat_page.dart';
import '../bloc/arsip_bloc.dart';
import '../widgets/surat_list_tile.dart';

/// Arsip surat: grup per bulan, pencarian semua kolom, aksi per surat.
class ArsipPage extends StatefulWidget {
  const ArsipPage({super.key});

  @override
  State<ArsipPage> createState() => _ArsipPageState();
}

class _ArsipPageState extends State<ArsipPage> {
  final _pencarian = TextEditingController();

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  Future<void> _tanganiAksi(Surat surat, AksiSurat aksi) async {
    switch (aksi) {
      case AksiSurat.lihatPdf:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PratinjauSuratPage(surat: surat)),
        );
      case AksiSurat.bagikanPdf:
        // Pembuatan PDF bisa gagal (mis. data/aset bermasalah):
        // tangkap dan beri pesan, jangan jadi error tanpa umpan balik.
        try {
          final pdfService = context.read<PdfService>();
          final pengaturanRepository = context.read<PengaturanRepository>();
          final asetService = context.read<AsetService>();
          final pengaturan = await pengaturanRepository.ambil();
          final aset = await asetService.muatAktif();
          if (!mounted) return;
          final bytes =
              await pdfService.buatPdf(surat, pengaturan, aset: aset);
          await Printing.sharePdf(
            bytes: bytes,
            filename: pdfService.namaBerkas(surat),
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal membuat PDF: $e')),
          );
        }
      case AksiSurat.ajukanUlang:
        context.read<ArsipBloc>().add(ArsipSuratDiajukanUlang(surat.id!));
      case AksiSurat.hapus:
        final yakin = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Hapus surat?'),
            content: Text(
              'Surat nomor ${surat.nomorTampil} atas nama ${surat.nama} '
              'akan dihapus permanen dari arsip.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        );
        if (yakin == true && mounted) {
          context.read<ArsipBloc>().add(ArsipSuratDihapus(surat.id!));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ArsipBloc, ArsipState>(
      listener: (context, state) {
        if (state.suratHasilAjuan != null) {
          final baru = state.suratHasilAjuan!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Surat diajukan ulang dengan nomor ${baru.nomorTampil}',
              ),
            ),
          );
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PratinjauSuratPage(surat: baru)),
          );
        }
        if (state.pesanKesalahan != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.pesanKesalahan!)),
          );
        }
      },
      builder: (context, state) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: TextField(
                    controller: _pencarian,
                    decoration: InputDecoration(
                      hintText:
                          'Cari nama, alamat, nomor polisi, nomor rangka…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _pencarian.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _pencarian.clear();
                                context
                                    .read<ArsipBloc>()
                                    .add(const ArsipPencarianDiubah(''));
                              },
                            ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (nilai) => context
                        .read<ArsipBloc>()
                        .add(ArsipPencarianDiubah(nilai)),
                  ),
                ),
              ),
            ),
            Expanded(child: _daftar(state)),
          ],
        );
      },
    );
  }

  Widget _daftar(ArsipState state) {
    if (state.status == ArsipStatus.memuat && state.semua.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final surat = state.tersaring;
    if (surat.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            state.query.trim().isEmpty
                ? 'Belum ada surat di arsip.\nBuat surat pertama dari tab Buat Surat.'
                : 'Tidak ada surat yang cocok dengan "${state.query}".',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // Kelompokkan per bulan terbit (daftar sudah terurut terbaru dulu).
    final grup = <String, List<Surat>>{};
    for (final s in surat) {
      grup.putIfAbsent(formatBulanTahun(s.tanggalTerbit), () => []).add(s);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: ListView(
          children: [
            for (final entri in grup.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(
                  '${entri.key} (${entri.value.length} surat)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              for (final s in entri.value)
                SuratListTile(
                  surat: s,
                  onAksi: (aksi) => _tanganiAksi(s, aksi),
                ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
