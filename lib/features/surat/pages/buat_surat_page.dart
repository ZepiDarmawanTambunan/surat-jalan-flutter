import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/retro_theme.dart';
import '../../../core/utils/format_id.dart';
import '../../../data/models/surat.dart';
import '../../../widgets/kartu_kertas.dart';
import '../../../data/repositories/surat_repository.dart';
import '../../arsip/bloc/arsip_bloc.dart';
import '../bloc/buat_surat_bloc.dart';
import 'pratinjau_surat_page.dart';

/// Memaksa setiap ketikan menjadi HURUF BESAR langsung saat
/// mengetik — isian surat keterangan selalu kapital, mengikuti
/// format dokumen aslinya. (Lapisan repository juga menegakkan
/// hal yang sama saat menyimpan, untuk jalur masuk lain.)
class FormatterHurufBesar extends TextInputFormatter {
  const FormatterHurufBesar();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue nilaiLama,
    TextEditingValue nilaiBaru,
  ) {
    final besar = nilaiBaru.text.toUpperCase();
    if (besar == nilaiBaru.text) return nilaiBaru;
    return nilaiBaru.copyWith(
      text: besar,
      composing: TextRange.empty,
    );
  }
}

/// Formulir pembuatan Surat Keterangan baru.
class BuatSuratPage extends StatefulWidget {
  const BuatSuratPage({super.key});

  @override
  State<BuatSuratPage> createState() => _BuatSuratPageState();
}

class _BuatSuratPageState extends State<BuatSuratPage> {
  VarianSurat _varian = VarianSurat.sjj;
  ModeNomor _modeNomor = ModeNomor.otomatis;
  String? _namaError;
  String? _nomorManualError;

  final _nomorManual = TextEditingController();
  final _nama = TextEditingController();
  final _pekerjaan = TextEditingController();
  final _alamat = TextEditingController();
  final _noKtp = TextEditingController();
  final _nomorPolisi = TextEditingController();
  final _merek = TextEditingController();
  final _jenis = TextEditingController();
  final _nomorRangka = TextEditingController();
  final _nomorMesin = TextEditingController();
  final _warna = TextEditingController();
  final _atasNama = TextEditingController();
  final _alamatKendaraan = TextEditingController();

  @override
  void dispose() {
    _nomorManual.dispose();
    for (final c in [
      _nama,
      _pekerjaan,
      _alamat,
      _noKtp,
      _nomorPolisi,
      _merek,
      _jenis,
      _nomorRangka,
      _nomorMesin,
      _warna,
      _atasNama,
      _alamatKendaraan,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Mengosongkan seluruh isian formulir dan mengembalikan pilihan ke
  /// bawaan — dipanggil begitu surat berhasil dibuat, agar formulir
  /// siap untuk input berikutnya.
  void _resetFormulir() {
    for (final c in [
      _nomorManual,
      _nama,
      _pekerjaan,
      _alamat,
      _noKtp,
      _nomorPolisi,
      _merek,
      _jenis,
      _nomorRangka,
      _nomorMesin,
      _warna,
      _atasNama,
      _alamatKendaraan,
    ]) {
      c.clear();
    }
    setState(() {
      _varian = VarianSurat.sjj;
      _modeNomor = ModeNomor.otomatis;
      _namaError = null;
      _nomorManualError = null;
    });
  }

  void _kirim() {
    final nama = _nama.text.trim();
    if (nama.isEmpty) {
      setState(() => _namaError = 'Nama wajib diisi');
      return;
    }
    if (_modeNomor == ModeNomor.manual && _nomorManual.text.trim().isEmpty) {
      setState(() => _nomorManualError = 'Nomor manual wajib diisi');
      return;
    }
    setState(() {
      _namaError = null;
      _nomorManualError = null;
    });
    String bersih(TextEditingController c) => c.text.trim();
    final draft = SuratDraft(
      varian: _varian,
      modeNomor: _modeNomor,
      nomorManual:
          _modeNomor == ModeNomor.manual ? _nomorManual.text.trim() : null,
      nama: nama,
      pekerjaan: bersih(_pekerjaan),
      alamat: bersih(_alamat),
      noKtp: bersih(_noKtp),
      nomorPolisi: bersih(_nomorPolisi),
      merekKendaraan: bersih(_merek),
      jenisKendaraan: bersih(_jenis),
      nomorRangka: bersih(_nomorRangka),
      nomorMesin: bersih(_nomorMesin),
      warna: bersih(_warna),
      atasNamaKendaraan: bersih(_atasNama),
      alamatKendaraan: bersih(_alamatKendaraan),
    );
    context.read<BuatSuratBloc>().add(BuatSuratDikirim(draft));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BuatSuratBloc, BuatSuratState>(
      listener: (context, state) {
        if (state.status == BuatSuratStatus.tersimpan &&
            state.suratTersimpan != null) {
          final surat = state.suratTersimpan!;
          // Surat berhasil dibuat & tersimpan: kosongkan semua input
          // sekarang juga, sebelum pratinjau dibuka, supaya formulir di
          // belakang pratinjau sudah bersih & siap input berikutnya.
          _resetFormulir();
          context.read<ArsipBloc>().add(const ArsipDimuat());
          Navigator.of(context)
              .push(
                MaterialPageRoute(
                  builder: (_) => PratinjauSuratPage(surat: surat),
                ),
              )
              .then((_) {
            if (!context.mounted) return;
            context.read<BuatSuratBloc>().add(const BuatSuratDireset());
            context.read<BuatSuratBloc>().add(const BuatSuratDimuat());
          });
        }
        if (state.status == BuatSuratStatus.gagal &&
            state.pesanKesalahan != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.pesanKesalahan!)),
          );
        }
      },
      builder: (context, state) {
        final menyimpan = state.status == BuatSuratStatus.menyimpan;
        final tanggal = state.tanggalHariIni ?? WaktuJakarta.now();
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KartuKertas(
                    isi: RetroWarna.kuningLembut,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _modeNomor == ModeNomor.otomatis
                              ? 'NOMOR SURAT BERIKUTNYA'
                              : 'NOMOR SURAT MANUAL',
                          style: gayaMono(ukuran: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Nomor: ${_modeNomor == ModeNomor.otomatis ? state.nomorBerikutnyaTampil : (_nomorManual.text.trim().isEmpty ? '(ketik di bawah)' : _nomorManual.text.trim())}',
                          style: gayaMono(ukuran: 15, berat: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tanggal cetak: ${formatTanggalPanjang(tanggal)} '
                          '(otomatis, hari ini)',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Varian dokumen',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<VarianSurat>(
                    segments: const [
                      ButtonSegment(
                        value: VarianSurat.sjj,
                        icon: Icon(Icons.qr_code_2),
                        label: Text('SJJ — dengan barcode'),
                      ),
                      ButtonSegment(
                        value: VarianSurat.sij,
                        icon: Icon(Icons.article_outlined),
                        label: Text('SIJ — tanpa barcode'),
                      ),
                    ],
                    selected: {_varian},
                    onSelectionChanged: (pilihan) =>
                        setState(() => _varian = pilihan.first),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Nomor surat',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ModeNomor>(
                    segments: const [
                      ButtonSegment(
                        value: ModeNomor.otomatis,
                        icon: Icon(Icons.auto_mode),
                        label: Text('Otomatis'),
                      ),
                      ButtonSegment(
                        value: ModeNomor.manual,
                        icon: Icon(Icons.edit_note),
                        label: Text('Manual / Custom'),
                      ),
                    ],
                    selected: {_modeNomor},
                    onSelectionChanged: (pilihan) {
                      final mode = pilihan.first;
                      setState(() {
                        _modeNomor = mode;
                        // Beri contoh format otomatis saat pertama beralih.
                        if (mode == ModeNomor.manual &&
                            _nomorManual.text.trim().isEmpty) {
                          _nomorManual.text = state.nomorBerikutnyaTampil;
                        }
                      });
                    },
                  ),
                  if (_modeNomor == ModeNomor.manual) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nomorManual,
                      onChanged: (_) => setState(() {}),
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: const [FormatterHurufBesar()],
                      maxLength: BatasIsian.nomorManual,
                      decoration: InputDecoration(
                        labelText: 'Nomor surat lengkap (manual)',
                        hintText: '/ 1025 / XI / 2026 / LANTAS',
                        errorText: _nomorManualError,
                        counterText: '',
                        helperText: 'Dipakai apa adanya di dokumen & arsip; '
                            'tidak memakan nomor urut otomatis.',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'Data pemohon',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _kolom(
                    controller: _nama,
                    maks: BatasIsian.nama,
                    label: 'Nama *',
                    errorText: _namaError,
                  ),
                  _pasangan(
                    _kolom(
                      controller: _pekerjaan,
                      maks: BatasIsian.pekerjaan,
                      label: 'Pekerjaan',
                    ),
                    _kolom(
                      controller: _noKtp,
                      maks: BatasIsian.noKtp,
                      label: 'No. KTP',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  _kolom(
                    controller: _alamat,
                    maks: BatasIsian.alamat,
                    label: 'Alamat',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Data kendaraan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _pasangan(
                    _kolom(
                      controller: _nomorPolisi,
                      maks: BatasIsian.nomorPolisi,
                      label: 'a. Nomor Polisi',
                    ),
                    _kolom(
                      controller: _merek,
                      maks: BatasIsian.merekKendaraan,
                      label: 'b. Merek Kendaraan',
                    ),
                  ),
                  _pasangan(
                    _kolom(
                      controller: _jenis,
                      maks: BatasIsian.jenisKendaraan,
                      label: 'c. Jenis Kendaraan',
                    ),
                    _kolom(
                      controller: _nomorRangka,
                      maks: BatasIsian.nomorRangka,
                      label: 'd. Nomor Rangka',
                    ),
                  ),
                  _pasangan(
                    _kolom(
                      controller: _nomorMesin,
                      maks: BatasIsian.nomorMesin,
                      label: 'e. Nomor Mesin',
                    ),
                    _kolom(
                      controller: _warna,
                      maks: BatasIsian.warna,
                      label: 'f. Warna',
                    ),
                  ),
                  _kolom(
                    controller: _atasNama,
                    maks: BatasIsian.atasNamaKendaraan,
                    label: 'g. Atas Nama Kendaraan',
                  ),
                  _kolom(
                    controller: _alamatKendaraan,
                    maks: BatasIsian.alamatKendaraan,
                    label: 'h. Alamat Kendaraan',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: menyimpan ? null : _kirim,
                    icon: menyimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf),
                    label: const Text('Buat Surat & Lihat PDF'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '* Nama wajib diisi, kolom lain boleh kosong. Surat yang '
                    'dibuat langsung tersimpan di Arsip.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Dua kolom isian berdampingan di layar lebar (tablet & desktop,
  /// lebar formulir >= 680dp) agar formulir tidak memanjang ke
  /// bawah; di HP keduanya ditumpuk seperti biasa. Urutan isian
  /// tetap berurutan di kedua mode.
  Widget _pasangan(Widget kiri, Widget kanan) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [kiri, kanan],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: kiri),
            const SizedBox(width: 12),
            Expanded(child: kanan),
          ],
        );
      },
    );
  }

  Widget _kolom({
    required TextEditingController controller,
    required String label,
    required int maks,
    String? errorText,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: const [FormatterHurufBesar()],
        maxLines: maxLines,
        // Batas isian yang sama seperti penjaga di repository —
        // data ekstrem dicegah sejak diketik, bukan ditolak
        // belakangan. Penghitung bawaan disembunyikan.
        maxLength: maks,
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
