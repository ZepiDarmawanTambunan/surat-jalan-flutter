import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/models/aset_dokumen.dart';
import '../../../data/models/pengaturan.dart';
import '../../../widgets/kartu_kertas.dart';
import '../../arsip/bloc/arsip_bloc.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../surat/bloc/buat_surat_bloc.dart';
import '../bloc/aset_bloc.dart';
import '../bloc/database_bloc.dart';
import '../bloc/pengaturan_bloc.dart';

/// Halaman Pengaturan: kop surat (daerah & alamat kantor), blok tanda
/// tangan, aset dokumen, dan ekspor/impor database.
///
/// Isi halaman berbeda per peran — seksi yang bukan hak admin TIDAK
/// dirender sama sekali untuk admin:
/// - **Admin**: Penandatangan, Aset Tanda Tangan (khusus aset TTD),
///   dan Database (ekspor .db/.sql + impor).
/// - **Superadmin**: semua seksi di atas ditambah Kop Surat dan
///   Aset Dokumen lengkap (5 aset).
///
/// Pemeriksaan peran juga dipertahankan di lapisan Bloc: kop & aset
/// selain TTD khusus superadmin; penandatangan, aset TTD, dan database
/// boleh kedua peran.
class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  final _daerah = TextEditingController();
  final _alamatKantor = TextEditingController();
  final _nama = TextEditingController();
  final _pangkatNrp = TextEditingController();
  final _jabatan = TextEditingController();
  final _anBaris = TextEditingController();
  final _kota = TextEditingController();
  bool _sudahDiisi = false;

  @override
  void dispose() {
    for (final c in [
      _daerah,
      _alamatKantor,
      _nama,
      _pangkatNrp,
      _jabatan,
      _anBaris,
      _kota,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _isiDari(Pengaturan p) {
    _daerah.text = p.namaDaerah;
    _alamatKantor.text = p.alamatKantor;
    _nama.text = p.namaPenandatangan;
    _pangkatNrp.text = p.pangkatNrp;
    _jabatan.text = p.jabatan;
    _anBaris.text = p.anBaris;
    _kota.text = p.kota;
    _sudahDiisi = true;
  }

  String _nilai(TextEditingController c, String bawaan) {
    final teks = c.text.trim();
    return teks.isEmpty ? bawaan : teks;
  }

  void _simpanKop() {
    context.read<PengaturanBloc>().add(KopDisimpan(
          namaDaerah: _nilai(_daerah, Pengaturan.defaultNamaDaerah),
          alamatKantor:
              _nilai(_alamatKantor, Pengaturan.defaultAlamatKantor),
        ));
  }

  void _simpanPenandatangan() {
    context.read<PengaturanBloc>().add(PenandatanganDisimpan(
          namaPenandatangan:
              _nilai(_nama, Pengaturan.defaultNamaPenandatangan),
          pangkatNrp: _nilai(_pangkatNrp, Pengaturan.defaultPangkatNrp),
          jabatan: _nilai(_jabatan, Pengaturan.defaultJabatan),
          anBaris: _nilai(_anBaris, Pengaturan.defaultAnBaris),
          kota: _nilai(_kota, Pengaturan.defaultKota),
        ));
  }

  void _snackbar(String pesan) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(pesan)));
  }

  // ---------------------------------------------------------------------------
  // Aset
  // ---------------------------------------------------------------------------

  Future<void> _gantiAset(JenisAset jenis) async {
    final berkas = await FilePicker.pickFile(type: FileType.image);
    if (berkas == null || !mounted) return;
    final path = berkas.path;
    if (path == null) {
      _snackbar('Berkas tidak bisa dibaca dari perangkat ini.');
      return;
    }
    context.read<AsetBloc>().add(AsetDiganti(jenis, path));
  }

  // ---------------------------------------------------------------------------
  // Database
  // ---------------------------------------------------------------------------

  Future<void> _imporDatabase() async {
    final berkas = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['db'],
    );
    if (berkas == null || !mounted) return;
    final path = berkas.path;
    if (path == null) {
      _snackbar('Berkas tidak bisa dibaca dari perangkat ini.');
      return;
    }
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Impor database?'),
        content: const Text(
          'PERINGATAN: impor akan MENIMPA SEMUA DATA saat ini — seluruh '
          'arsip surat dan pengaturan diganti dengan isi berkas cadangan '
          'yang dipilih. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Timpa & Impor'),
          ),
        ],
      ),
    );
    if (yakin == true && mounted) {
      context.read<DatabaseBloc>().add(DatabaseImporDiminta(path));
    }
  }

  void _muatUlangSemua() {
    _sudahDiisi = false;
    context.read<PengaturanBloc>().add(const PengaturanDimuat());
    context.read<ArsipBloc>().add(const ArsipDimuat());
    context.read<BuatSuratBloc>().add(const BuatSuratDimuat());
    context.read<AuthBloc>().add(const AuthSesiDiperiksa());
    context.read<AsetBloc>().add(const AsetDimuat());
  }

  // ---------------------------------------------------------------------------
  // Bangun tampilan
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final pengguna = authState.pengguna;
        if (pengguna == null) {
          // Tanpa sesi tidak seharusnya sampai ke halaman ini (shell
          // hanya tampil setelah masuk); tampilkan penolakan sederhana.
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: const KartuKertas(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_outline, size: 40),
                      SizedBox(height: 10),
                      Text(
                        'Akses ditolak',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Masuk dulu untuk membuka Pengaturan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return _isiHalaman(superadmin: pengguna.peran.adalahSuperadmin);
      },
    );
  }

  Widget _isiHalaman({required bool superadmin}) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PengaturanBloc, PengaturanState>(
          listener: (context, state) {
            if (state.status == PengaturanStatus.siap && !_sudahDiisi) {
              _isiDari(state.pengaturan);
            }
            if (state.status == PengaturanStatus.tersimpan) {
              _snackbar('Pengaturan tersimpan.');
            }
            if (state.status == PengaturanStatus.gagal &&
                state.pesanKesalahan != null) {
              _snackbar(state.pesanKesalahan!);
            }
          },
        ),
        BlocListener<AsetBloc, AsetState>(
          listener: (context, state) {
            if (state.pesan != null &&
                (state.status == AsetStatus.siap ||
                    state.status == AsetStatus.gagal)) {
              _snackbar(state.pesan!);
            }
          },
        ),
        BlocListener<DatabaseBloc, DatabaseState>(
          listener: (context, state) async {
            if (state.status == DatabaseStatus.eksporSiap &&
                state.berkasHasil != null) {
              final berkas = state.berkasHasil!;
              await SharePlus.instance.share(
                ShareParams(
                  files: [XFile(berkas.path)],
                  text: 'Cadangan database aplikasi Surat Jalan',
                ),
              );
            }
            if (state.status == DatabaseStatus.imporSelesai) {
              _muatUlangSemua();
              if (state.pesan != null) _snackbar(state.pesan!);
            }
            if (state.status == DatabaseStatus.gagal &&
                state.pesan != null) {
              _snackbar(state.pesan!);
            }
          },
        ),
      ],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Seksi kop khusus superadmin — tidak dirender untuk
                // admin sama sekali.
                if (superadmin) ...[
                  _seksiKop(),
                  const SizedBox(height: 20),
                ],
                _seksiTandaTangan(),
                const SizedBox(height: 20),
                if (superadmin)
                  _seksiAset(
                    judul: 'Aset dokumen',
                    keterangan:
                        'Logo, cap, tanda tangan, dan latar watermark '
                        'yang tercetak di PDF. Ganti dengan gambar '
                        'unggahan atau kembalikan ke bawaan.',
                    daftarJenis: JenisAset.values,
                  )
                else
                  _seksiAset(
                    judul: 'Aset tanda tangan',
                    keterangan:
                        'Gambar tanda tangan yang tercetak di PDF. '
                        'Ganti dengan gambar unggahan atau kembalikan '
                        'ke bawaan.',
                    daftarJenis: const [JenisAset.ttd],
                  ),
                const SizedBox(height: 20),
                _seksiDatabase(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _judulSeksi(String teks) {
    return Text(
      teks,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }

  Widget _seksiKop() {
    return BlocBuilder<PengaturanBloc, PengaturanState>(
      builder: (context, state) {
        final menyimpan = state.status == PengaturanStatus.menyimpan;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _judulSeksi('Kop surat'),
            const SizedBox(height: 4),
            const Text(
              'Baris daerah dan alamat kantor pada blok kop di sisi '
              'kiri dokumen (teksnya rata tengah di dalam blok).',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            _kolom(_daerah, 'Nama Daerah (dirender: DAERAH ...)'),
            _kolom(_alamatKantor, 'Alamat Kantor'),
            FilledButton.icon(
              onPressed: menyimpan ? null : _simpanKop,
              icon: const Icon(Icons.save),
              label: const Text('Simpan Kop Surat'),
            ),
          ],
        );
      },
    );
  }

  Widget _seksiTandaTangan() {
    return BlocBuilder<PengaturanBloc, PengaturanState>(
      builder: (context, state) {
        final menyimpan = state.status == PengaturanStatus.menyimpan;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _judulSeksi('Penandatangan'),
            const SizedBox(height: 4),
            const Text(
              'Nilai ini tercetak di blok tanda tangan surat yang '
              'dibuat berikutnya.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            _kolom(_nama, 'Nama penandatangan'),
            _kolom(_pangkatNrp, 'Pangkat / NRP'),
            _kolom(_jabatan, 'Jabatan'),
            _kolom(_anBaris, 'Baris a.n. (atas nama)'),
            _kolom(_kota, 'Kota tempat dikeluarkan'),
            FilledButton.icon(
              onPressed: menyimpan ? null : _simpanPenandatangan,
              icon: const Icon(Icons.save),
              label: const Text('Simpan Penandatangan'),
            ),
          ],
        );
      },
    );
  }

  Widget _seksiAset({
    required String judul,
    required String keterangan,
    required List<JenisAset> daftarJenis,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _judulSeksi(judul),
        const SizedBox(height: 4),
        Text(
          keterangan,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 12),
        BlocBuilder<AsetBloc, AsetState>(
          builder: (context, state) {
            if (state.status == AsetStatus.memuat ||
                state.status == AsetStatus.awal) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                for (final jenis in daftarJenis) _barisAset(jenis, state),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _barisAset(JenisAset jenis, AsetState state) {
    final bytes = state.aset.untukJenis(jenis);
    final unggahan = state.memakaiUnggahan(jenis);
    final tombolGanti = OutlinedButton(
      onPressed: () => _gantiAset(jenis),
      child: const Text('Ganti'),
    );
    final tombolBawaan = OutlinedButton(
      onPressed: unggahan
          ? () => context.read<AsetBloc>().add(AsetDikembalikan(jenis))
          : null,
      child: const Text('Bawaan'),
    );
    final pratinjauDanLabel = Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFF23201A), width: 1.2),
          ),
          child: bytes == null
              ? const Icon(Icons.image_not_supported_outlined)
              : Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  // Gambar tersimpan yang rusak tidak boleh
                  // meledakkan halaman — tampilkan ikon penanda.
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                jenis.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                unggahan ? 'Memakai gambar unggahan' : 'Gambar bawaan',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KartuKertas(
        offset: 3,
        padding: const EdgeInsets.all(10),
        // Responsif: di kartu sempit (HP) tombol Ganti/Bawaan pindah
        // ke baris sendiri di bawah pratinjau — sebaris penuh
        // overflow 20px di lebar 360dp. Di kartu lebar tetap
        // sebaris seperti biasa.
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 540) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  pratinjauDanLabel,
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: tombolGanti),
                      const SizedBox(width: 8),
                      Expanded(child: tombolBawaan),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: pratinjauDanLabel),
                const SizedBox(width: 8),
                tombolGanti,
                const SizedBox(width: 6),
                tombolBawaan,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _seksiDatabase() {
    return BlocBuilder<DatabaseBloc, DatabaseState>(
      builder: (context, state) {
        final bekerja = state.status == DatabaseStatus.bekerja;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _judulSeksi('Database (cadangan & pindah perangkat)'),
            const SizedBox(height: 4),
            const Text(
              'Ekspor untuk mencadangkan / memindahkan data ke perangkat '
              'lain. Impor menimpa semua data saat ini.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: bekerja
                  ? null
                  : () => context
                      .read<DatabaseBloc>()
                      .add(const DatabaseEksporDiminta()),
              icon: const Icon(Icons.upload_file),
              label: const Text('Ekspor Database (.db)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: bekerja
                  ? null
                  : () => context
                      .read<DatabaseBloc>()
                      .add(const DatabaseEksporSqlDiminta()),
              icon: const Icon(Icons.description_outlined),
              label: const Text('Ekspor Dump SQL (.sql)'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: bekerja ? null : _imporDatabase,
              icon: const Icon(Icons.download),
              label: const Text('Impor Database (.db)'),
            ),
            if (bekerja) ...[
              const SizedBox(height: 10),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        );
      },
    );
  }

  Widget _kolom(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
