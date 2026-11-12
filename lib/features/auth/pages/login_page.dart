import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/retro_theme.dart';
import '../../../widgets/kartu_kertas.dart';
import '../bloc/auth_bloc.dart';

/// Path aset logo aplikasi.
const String pathLogoAplikasiLogin = 'assets/app_logo/logo_aplikasi.png';

/// Layar login username + kata sandi, bergaya retro prototipe.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _sandi = TextEditingController();
  bool _sembunyikanSandi = true;

  @override
  void dispose() {
    _username.dispose();
    _sandi.dispose();
    super.dispose();
  }

  void _masuk() {
    context
        .read<AuthBloc>()
        .add(AuthMasukDiminta(_username.text, _sandi.text));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                final memproses = state.status == AuthStatus.memproses;
                return KartuKertas(
                  offset: 6,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          pathLogoAplikasiLogin,
                          width: 84,
                          height: 84,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.directions_car, size: 72),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'SURAT JALAN',
                          style: gayaMono(
                            ukuran: 13,
                            warna: RetroWarna.merahBata,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'Surat Keterangan Ditlantas',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'Masuk dengan akun petugas untuk melanjutkan.',
                          style: TextStyle(color: Colors.black54),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _username,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _sandi,
                        obscureText: _sembunyikanSandi,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _masuk(),
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _sembunyikanSandi
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _sembunyikanSandi = !_sembunyikanSandi,
                            ),
                          ),
                        ),
                      ),
                      if (state.status == AuthStatus.belumMasuk &&
                          state.pesan != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBE3DC),
                            border:
                                Border.all(color: RetroWarna.merahBata),
                          ),
                          child: Text(
                            state.pesan!,
                            style: const TextStyle(
                              color: RetroWarna.merahBata,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: memproses ? null : _masuk,
                        icon: memproses
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: const Text('Masuk'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
