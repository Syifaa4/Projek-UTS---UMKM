import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/dependencies.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../core/widgets/splash_view.dart';
import '../core/widgets/state_view.dart';
import '../daftar_produk/daftar_produk_screen.dart';
import '../home/home_screen.dart';
import '../input/input_screen.dart';
import '../profil/profil_screen.dart';
import '../restok/restok_screen.dart';
import 'nav_melayang.dart';
import 'tab_nav.dart';

/// Kerangka utama: 5 tab.
/// Beranda · Produk · Catat · Restok (badge) · Profil
/// Tabungan dibuka dari Beranda dan Profil.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = TabAplikasi.beranda;
  int _restokSub = 0;
  int _restokVersi = 0;
  late Future<void> _siap;

  @override
  void initState() {
    super.initState();
    _siap = siapkanData(context);
  }

  void _ulangi() => setState(() => _siap = siapkanData(context));

  /// Pindah tab dari layar lain. Untuk tab Restok, [sub] memilih
  /// bagian yang langsung terbuka (0 usulan, 1 pesanan, 2 supplier).
  void _pindah(int tab, {int sub = 0}) {
    setState(() {
      if (tab == TabAplikasi.restok) {
        _restokSub = sub;
        _restokVersi++; // membuat ulang layar Restok agar sub-tab berganti
      }
      _index = tab;
    });
  }

  PreferredSizeWidget? _appBar() {
    switch (_index) {
      case TabAplikasi.beranda:
        return AppBar(title: const Text('DAGIRA'));
      case TabAplikasi.produk:
        return AppBar(title: const Text('Produk'));
      case TabAplikasi.profil:
        return AppBar(title: const Text('Profil'));
      default:
        return null; // Catat dan Restok punya AppBar sendiri
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _siap,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SplashView();
        }
        if (snap.hasError) {
          return Scaffold(
            body: StateView(
              gambar: 'assets/images/no-internet.png',
              judul: 'Gagal menyiapkan data',
              pesan: 'Periksa koneksi lalu coba lagi.',
              tombol: 'Coba lagi',
              aksi: _ulangi,
            ),
          );
        }
        return _utama(context);
      },
    );
  }

  Widget _utama(BuildContext context) {
    final halaman = <Widget>[
      HomeScreen(onGoto: _pindah),
      const DaftarProdukScreen(),
      InputScreen(onGoto: _pindah),
      RestokScreen(key: ValueKey('restok$_restokVersi'), tabAwal: _restokSub),
      ProfilScreen(onGoto: _pindah),
    ];

    return Scaffold(
      extendBody: true,
      appBar: _appBar(),
      body: IndexedStack(index: _index, children: halaman),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Consumer<PesananRepository>(
            builder: (_, pesanan, _) => NavMelayang(
              index: _index,
              onTap: (i) => setState(() => _index = i),
              item: [
                const NavItem(Icons.home_outlined, Icons.home, 'Beranda'),
                const NavItem(
                    Icons.category_outlined, Icons.category, 'Produk'),
                const NavItem(
                    Icons.add_circle_outline, Icons.add_circle, 'Catat'),
                NavItem(Icons.local_shipping_outlined, Icons.local_shipping,
                    'Restok',
                    badge: pesanan.jumlahBelumSelesai),
                const NavItem(Icons.person_outline, Icons.person, 'Profil'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}