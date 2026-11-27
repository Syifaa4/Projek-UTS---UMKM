import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/profil_repository.dart';
import '../auth/masuk_screen.dart';
import '../core/widgets/splash_view.dart';
import '../core/widgets/state_view.dart';
import '../onboarding/onboarding_screen.dart';
import '../setup/setup_usaha_screen.dart';
import '../shell/app_shell.dart';

/// Penentu layar pertama. Urutan:
/// Perkenalan -> Masuk -> Setup usaha -> Aplikasi utama.
/// Tiap tahap tersimpan, jadi tidak diulang saat aplikasi dibuka lagi.
class AlurAwal extends StatefulWidget {
  const AlurAwal({super.key});

  @override
  State<AlurAwal> createState() => _AlurAwalState();
}

class _AlurAwalState extends State<AlurAwal> {
  late Future<void> _siap;

  @override
  void initState() {
    super.initState();
    _siap = context.read<ProfilRepository>().muat();
  }

  void _ulangi() => setState(
      () => _siap = context.read<ProfilRepository>().muat(paksa: true));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _siap,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SplashView(pesan: 'Membuka DAGIRA...');
        }
        if (snap.hasError) {
          return Scaffold(
            body: StateView(
              gambar: 'assets/images/no-internet.png',
              judul: 'Gagal membuka aplikasi',
              pesan: 'Coba lagi sebentar.',
              tombol: 'Coba lagi',
              aksi: _ulangi,
            ),
          );
        }
        final p = context.watch<ProfilRepository>().pengaturan;
        final Widget layar;
        if (!p.sudahIntro) {
          layar = const OnboardingScreen(key: ValueKey('intro'));
        } else if (!p.sudahMasuk) {
          layar = const MasukScreen(key: ValueKey('masuk'));
        } else if (!p.sudahOnboarding) {
          layar = const SetupUsahaScreen(key: ValueKey('setup'));
        } else {
          layar = const AppShell(key: ValueKey('utama'));
        }
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: layar,
        );
      },
    );
  }
}
