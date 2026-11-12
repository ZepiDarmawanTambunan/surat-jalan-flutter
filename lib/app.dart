import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/retro_theme.dart';
import 'core/utils/format_id.dart';
import 'data/models/pengguna.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/pengaturan_repository.dart';
import 'data/repositories/surat_repository.dart';
import 'data/services/aset_service.dart';
import 'data/services/database_service.dart';
import 'data/services/pdf_service.dart';
import 'features/arsip/bloc/arsip_bloc.dart';
import 'features/arsip/pages/arsip_page.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/pages/login_page.dart';
import 'features/beranda/pages/beranda_page.dart';
import 'features/pengaturan/bloc/aset_bloc.dart';
import 'features/pengaturan/bloc/database_bloc.dart';
import 'features/pengaturan/bloc/pengaturan_bloc.dart';
import 'features/pengaturan/pages/pengaturan_page.dart';
import 'features/surat/bloc/buat_surat_bloc.dart';
import 'features/surat/pages/buat_surat_page.dart';
import 'widgets/kartu_kertas.dart';
import 'widgets/menu_aplikasi.dart';

/// Path aset logo aplikasi (dipakai sidebar & beranda).
const String pathLogoAplikasi = 'assets/app_logo/logo_aplikasi.png';

/// Akar aplikasi: menyuntikkan repository (Service → Repository) dan Bloc.
///
/// Alur masuk: sesi tersimpan diperiksa oleh [AuthBloc]; belum masuk →
/// layar Login; sudah masuk → shell navigasi dengan menu sesuai peran.
class SuratJalanApp extends StatelessWidget {
  const SuratJalanApp({
    super.key,
    required this.suratRepository,
    required this.pengaturanRepository,
    required this.authRepository,
    required this.pdfService,
    required this.asetService,
    required this.databaseService,
  });

  final SuratRepository suratRepository;
  final PengaturanRepository pengaturanRepository;
  final AuthRepository authRepository;
  final PdfService pdfService;
  final AsetService asetService;
  final DatabaseService databaseService;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: suratRepository),
        RepositoryProvider.value(value: pengaturanRepository),
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: pdfService),
        RepositoryProvider.value(value: asetService),
        RepositoryProvider.value(value: databaseService),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                AuthBloc(authRepository)..add(const AuthSesiDiperiksa()),
          ),
          BlocProvider(
            create: (_) =>
                BuatSuratBloc(suratRepository)..add(const BuatSuratDimuat()),
          ),
          BlocProvider(
            create: (_) =>
                ArsipBloc(suratRepository)..add(const ArsipDimuat()),
          ),
          BlocProvider(
            create: (_) => PengaturanBloc(pengaturanRepository, authRepository)
              ..add(const PengaturanDimuat()),
          ),
          BlocProvider(
            create: (_) => AsetBloc(asetService, authRepository)
              ..add(const AsetDimuat()),
          ),
          BlocProvider(
            create: (_) => DatabaseBloc(databaseService),
          ),
        ],
        child: MaterialApp(
          title: 'Surat Jalan — Surat Keterangan Ditlantas',
          debugShowCheckedModeBanner: false,
          theme: temaRetro(),
          builder: (context, child) => BlocListener<AuthBloc, AuthState>(
            listenWhen: (sebelum, sesudah) =>
                sesudah.pesan != null && sebelum.pesan != sesudah.pesan,
            listener: (context, state) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.pesan!)),
              );
            },
            child: child ?? const SizedBox.shrink(),
          ),
          home: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              if (state.sudahMasuk) {
                return BerandaShell(pengguna: state.pengguna!);
              }
              if (state.status == AuthStatus.awal) {
                return const _LayarPemuat();
              }
              return const LoginPage();
            },
          ),
        ),
      ),
    );
  }
}

/// Layar pemuat singkat saat sesi tersimpan sedang diperiksa.
class _LayarPemuat extends StatelessWidget {
  const _LayarPemuat();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Kerangka navigasi bersidebar ala prototipe:
/// - PC (>= 1024dp): sidebar tetap 264px di kiri.
/// - Tablet (600–1023dp): NavigationRail ikon + label.
/// - HP (< 600dp): sidebar jadi drawer dari tombol menu + navigasi bawah.
///
/// Menu yang tampil mengikuti peran pengguna yang masuk
/// (lihat [MenuAplikasi.daftarUntuk]).
class BerandaShell extends StatefulWidget {
  const BerandaShell({super.key, required this.pengguna});

  final Pengguna pengguna;

  @override
  State<BerandaShell> createState() => _BerandaShellState();
}

class _BerandaShellState extends State<BerandaShell> {
  MenuAplikasi _menuAktif = MenuAplikasi.beranda;

  List<MenuAplikasi> get _menuTerlihat =>
      MenuAplikasi.daftarUntuk(widget.pengguna.peran);

  void _pilih(MenuAplikasi menu) {
    if (!_menuTerlihat.contains(menu)) return;
    setState(() => _menuAktif = menu);
    if (menu == MenuAplikasi.buatSurat) {
      context.read<BuatSuratBloc>().add(const BuatSuratDimuat());
    }
    if (menu == MenuAplikasi.arsip) {
      // Segarkan arsip setiap kali menu Arsip dibuka.
      context.read<ArsipBloc>().add(const ArsipDimuat());
    }
  }

  Widget _halaman(MenuAplikasi menu) {
    switch (menu) {
      case MenuAplikasi.beranda:
        return BerandaPage(onNavigasi: _pilih);
      case MenuAplikasi.buatSurat:
        return const BuatSuratPage();
      case MenuAplikasi.arsip:
        return const ArsipPage();
      case MenuAplikasi.pengaturan:
        return const PengaturanPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final menu = _menuTerlihat;
    // Pagar: menu aktif tidak boleh berada di luar daftar terlihat.
    final aktif = menu.contains(_menuAktif) ? _menuAktif : menu.first;
    final index = menu.indexOf(aktif);
    final isi = IndexedStack(
      index: index,
      children: [for (final m in menu) _halaman(m)],
    );
    final lebar = MediaQuery.sizeOf(context).width;

    if (lebar >= 1024) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(
              pengguna: widget.pengguna,
              menuTerlihat: menu,
              aktif: aktif,
              onPilih: _pilih,
            ),
            const VerticalDivider(width: 1.6, color: RetroWarna.tinta),
            Expanded(child: isi),
          ],
        ),
      );
    }

    if (lebar >= 600) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Surat Keterangan Ditlantas',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [_MenuAkun(pengguna: widget.pengguna)],
        ),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: (i) => _pilih(menu[i]),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final m in menu)
                  NavigationRailDestination(
                    icon: _ikonMenu(m, aktif: false),
                    selectedIcon: _ikonMenu(m, aktif: true),
                    label: Text(m.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1.6, color: RetroWarna.tinta),
            Expanded(child: isi),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Surat Keterangan Ditlantas',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [_MenuAkun(pengguna: widget.pengguna)],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: _Sidebar(
            pengguna: widget.pengguna,
            menuTerlihat: menu,
            aktif: aktif,
            onPilih: (m) {
              _pilih(m);
              Navigator.of(context).pop();
            },
          ),
        ),
      ),
      body: isi,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => _pilih(menu[i]),
        destinations: [
          for (final m in menu)
            NavigationDestination(
              icon: _ikonMenu(m, aktif: false),
              selectedIcon: _ikonMenu(m, aktif: true),
              label: m.label,
            ),
        ],
      ),
    );
  }

  /// Ikon menu; menu Arsip memakai lencana jumlah surat.
  Widget _ikonMenu(MenuAplikasi menu, {required bool aktif}) {
    final ikon = Icon(aktif ? menu.ikonAktif : menu.ikon);
    if (menu != MenuAplikasi.arsip) return ikon;
    return BlocBuilder<ArsipBloc, ArsipState>(
      builder: (context, state) {
        if (state.semua.isEmpty) return ikon;
        return Badge.count(count: state.semua.length, child: ikon);
      },
    );
  }
}

/// Isi sidebar: judul aplikasi, info pengguna, daftar menu,
/// kartu nomor berikutnya, dan aksi akun (ganti sandi / keluar).
class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.pengguna,
    required this.menuTerlihat,
    required this.aktif,
    required this.onPilih,
  });

  final Pengguna pengguna;
  final List<MenuAplikasi> menuTerlihat;
  final MenuAplikasi aktif;
  final ValueChanged<MenuAplikasi> onPilih;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 264,
      color: RetroWarna.kertasTerang,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset(
                pathLogoAplikasi,
                width: 46,
                height: 46,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.directions_car, size: 40),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SURAT JALAN',
                      style: gayaMono(ukuran: 12, warna: RetroWarna.merahBata),
                    ),
                    const Text(
                      'Surat Keterangan Ditlantas',
                      style:
                          TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _infoPengguna(context),
          const SizedBox(height: 14),
          for (final menu in menuTerlihat) _itemMenu(context, menu),
          const Spacer(),
          _kartuNomor(context),
        ],
      ),
    );
  }

  /// Kartu kecil pengguna yang masuk: nama, username, peran,
  /// plus tombol Ganti Kata Sandi dan Keluar.
  Widget _infoPengguna(BuildContext context) {
    return Container(
      decoration: dekorasiKertas(isi: RetroWarna.kertas, offset: 3),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_circle_outlined, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pengguna.namaTampil,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '@${pengguna.username}',
                      style: gayaMono(ukuran: 10.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              CapLabel(teks: pengguna.peran.label.toUpperCase()),
            ],
          ),
          const SizedBox(height: 6),
          // Wrap, BUKAN Row: dua tombol ini lebar alaminya melebihi
          // lebar kartu di sidebar 264dp (overflow terukur 137px).
          // Dengan Wrap, tombol Keluar turun ke baris berikutnya
          // bila tidak muat, di lebar berapa pun.
          Wrap(
            spacing: 4,
            runSpacing: 0,
            children: [
              TextButton.icon(
                onPressed: () => tampilkanDialogGantiSandi(context),
                icon: const Icon(Icons.key_outlined, size: 17),
                label: const Text('Ganti Sandi'),
              ),
              TextButton.icon(
                onPressed: () => context
                    .read<AuthBloc>()
                    .add(const AuthKeluarDiminta()),
                icon: const Icon(Icons.logout, size: 17),
                label: const Text('Keluar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _itemMenu(BuildContext context, MenuAplikasi menu) {
    final terpilih = menu == aktif;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onPilih(menu),
          child: Container(
            decoration: terpilih
                ? dekorasiKertas(isi: RetroWarna.kuning, offset: 3)
                : BoxDecoration(
                    border: Border.all(
                      color: Colors.transparent,
                      width: 1.6,
                    ),
                  ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(terpilih ? menu.ikonAktif : menu.ikon, size: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    menu.label,
                    style: TextStyle(
                      fontWeight:
                          terpilih ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (menu == MenuAplikasi.arsip)
                  BlocBuilder<ArsipBloc, ArsipState>(
                    builder: (context, state) => state.semua.isEmpty
                        ? const SizedBox.shrink()
                        : CapLabel(teks: '${state.semua.length}'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kartuNomor(BuildContext context) {
    return BlocBuilder<BuatSuratBloc, BuatSuratState>(
      builder: (context, state) {
        return KartuKertas(
          offset: 3,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('NOMOR BERIKUTNYA', style: gayaMono(ukuran: 10)),
              const SizedBox(height: 3),
              Text(
                state.nomorBerikutnyaTampil,
                style: gayaMono(ukuran: 12.5),
              ),
              const SizedBox(height: 6),
              Text(
                formatTanggalPanjang(WaktuJakarta.now()),
                style: const TextStyle(fontSize: 12.5, color: Colors.black54),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Menu akun ringkas untuk AppBar (tablet & HP): nama + peran,
/// dengan pilihan Ganti Kata Sandi dan Keluar.
class _MenuAkun extends StatelessWidget {
  const _MenuAkun({required this.pengguna});

  final Pengguna pengguna;

  @override
  Widget build(BuildContext context) {
    // Di HP sempit (<480dp) label peran disembunyikan dari AppBar
    // agar judul tidak terdesak — peran tetap terlihat di kepala
    // menu akun saat ikon ditekan.
    final tampilkanPeran = MediaQuery.sizeOf(context).width >= 480;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tampilkanPeran) CapLabel(teks: pengguna.peran.label.toUpperCase()),
        PopupMenuButton<String>(
          icon: const Icon(Icons.account_circle_outlined),
          tooltip: 'Akun: ${pengguna.namaTampil} (@${pengguna.username})',
          onSelected: (aksi) {
            if (aksi == 'sandi') {
              tampilkanDialogGantiSandi(context);
            } else if (aksi == 'keluar') {
              context.read<AuthBloc>().add(const AuthKeluarDiminta());
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Text(
                '${pengguna.namaTampil} (@${pengguna.username})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const PopupMenuItem<String>(
              value: 'sandi',
              child: ListTile(
                leading: Icon(Icons.key_outlined),
                title: Text('Ganti Kata Sandi'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const PopupMenuItem<String>(
              value: 'keluar',
              child: ListTile(
                leading: Icon(Icons.logout),
                title: Text('Keluar'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Dialog mengganti kata sandi pengguna yang sedang masuk
/// (kedua peran boleh; kata sandi lama diverifikasi oleh repository).
Future<void> tampilkanDialogGantiSandi(BuildContext context) async {
  final authBloc = context.read<AuthBloc>();
  final lama = TextEditingController();
  final baru = TextEditingController();
  final konfirmasi = TextEditingController();
  String? kesalahan;
  final terkirim = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: const Text('Ganti Kata Sandi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: lama,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Kata sandi lama',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: baru,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Kata sandi baru (min. 6 karakter)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: konfirmasi,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Ulangi kata sandi baru',
                border: OutlineInputBorder(),
              ),
            ),
            if (kesalahan != null) ...[
              const SizedBox(height: 10),
              Text(
                kesalahan!,
                style: const TextStyle(color: RetroWarna.merahBata),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (baru.text != konfirmasi.text) {
                setState(() =>
                    kesalahan = 'Ulangi kata sandi baru tidak sama.');
                return;
              }
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  if (terkirim == true) {
    authBloc.add(AuthSandiDiganti(sandiLama: lama.text, sandiBaru: baru.text));
  }
  lama.dispose();
  baru.dispose();
  konfirmasi.dispose();
}
