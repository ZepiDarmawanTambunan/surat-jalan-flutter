import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../../data/models/surat.dart';
import '../../../data/repositories/pengaturan_repository.dart';
import '../../../data/services/aset_service.dart';
import '../../../data/services/pdf_service.dart';

/// Pratinjau PDF surat: bisa dicetak dan dibagikan/disimpan dari sini.
class PratinjauSuratPage extends StatefulWidget {
  const PratinjauSuratPage({super.key, required this.surat});

  final Surat surat;

  @override
  State<PratinjauSuratPage> createState() => _PratinjauSuratPageState();
}

class _PratinjauSuratPageState extends State<PratinjauSuratPage> {
  late final Future<Uint8List> _pdfFuture;

  @override
  void initState() {
    super.initState();
    final pdfService = context.read<PdfService>();
    final pengaturanRepository = context.read<PengaturanRepository>();
    final asetService = context.read<AsetService>();
    _pdfFuture = pengaturanRepository.ambil().then(
          (pengaturan) async => pdfService.buatPdf(
            widget.surat,
            pengaturan,
            aset: await asetService.muatAktif(),
          ),
        );
  }

  Future<void> _bagikan() async {
    // Bila pembuatan PDF-nya yang gagal, tampilkan pesan — jangan
    // biarkan ketukan tombol Bagikan berakhir sebagai error diam.
    try {
      final pdfService = context.read<PdfService>();
      final bytes = await _pdfFuture;
      await Printing.sharePdf(
        bytes: bytes,
        filename: pdfService.namaBerkas(widget.surat),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pdfService = context.read<PdfService>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Surat ${widget.surat.nomorTampil}'),
        actions: [
          IconButton(
            onPressed: _bagikan,
            icon: const Icon(Icons.share),
            tooltip: 'Bagikan / simpan PDF',
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) => _pdfFuture,
        pdfFileName: pdfService.namaBerkas(widget.surat),
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
      ),
    );
  }
}
