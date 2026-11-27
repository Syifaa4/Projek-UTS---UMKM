import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/profil_repository.dart';
import '../core/theme/app_theme.dart';

class _Halaman {
  const _Halaman(this.ikon, this.judul, this.isi);
  final IconData ikon;
  final String judul, isi;
}

const _halaman = [
  _Halaman(
    Icons.receipt_long_rounded,
    'Catat usaha tanpa ribet',
    'Penjualan, pengeluaran, dan stok barang tercatat rapi. Cocok untuk makanan, fashion, kerajinan, warung, apa pun usahamu.',
  ),
  _Halaman(
    Icons.smart_toy_rounded,
    'Robot yang bantu restok',
    'DAGIRA menghitung kapan barangmu hampir habis dan berapa yang perlu dipesan. Kamu tinggal setuju atau tolak.',
  ),
  _Halaman(
    Icons.savings_rounded,
    'Uang usaha lebih tertata',
    'Bagi dana ke pos tabungan seperti listrik, sewa, atau umrah. Murni catatan, uangnya tetap di tanganmu.',
  ),
];

/// Perkenalan 3 halaman. Muncul sekali saja.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _i = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _selesai() => context.read<ProfilRepository>().selesaiIntro();

  void _lanjut() {
    if (_i == _halaman.length - 1) {
      _selesai();
    } else {
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final akhir = _i == _halaman.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: TextButton(
                onPressed: akhir ? null : _selesai,
                child: Text(akhir ? '' : 'Lewati'),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _ctrl,
              itemCount: _halaman.length,
              onPageChanged: (v) => setState(() => _i = v),
              itemBuilder: (_, i) {
                final h = _halaman[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [c.brand, c.accent],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: c.brand.withValues(alpha: 0.28),
                              blurRadius: 30,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Icon(h.ikon, size: 80, color: Colors.white),
                      ),
                      const SizedBox(height: 40),
                      Text(h.judul,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 12),
                      Text(h.isi,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 15,
                              height: 1.5)),
                    ],
                  ),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < _halaman.length; k++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: k == _i ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: k == _i ? c.accent : c.cardBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: FilledButton(
              onPressed: _lanjut,
              child: Text(akhir ? 'Mulai' : 'Lanjut'),
            ),
          ),
        ]),
      ),
    );
  }
}
