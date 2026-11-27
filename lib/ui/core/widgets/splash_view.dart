import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Layar pembuka saat data awal sedang disiapkan.
class SplashView extends StatelessWidget {
  const SplashView({super.key, this.pesan = 'Menyiapkan data usaha...'});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/images/logo.png',
              height: 72,
              errorBuilder: (_, _, _) => Text('DAGIRA',
                  style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: c.accent))),
          const SizedBox(height: 24),
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(pesan, style: TextStyle(color: c.textSecondary)),
        ]),
      ),
    );
  }
}
