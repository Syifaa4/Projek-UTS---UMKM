import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'ui/alur/alur_awal.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/theme/theme_controller.dart';
import 'ui/core/widgets/glass.dart';

class DagiraApp extends StatelessWidget {
  const DagiraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<ThemeController>();
    return MaterialApp(
      title: 'DAGIRA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.terang,
      darkTheme: AppTheme.gelap,
      themeMode: tema.mode,
      builder: (context, child) => GlassBackground(
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(tema.skalaTeks)),
          child: child!,
        ),
      ),
      // Perkenalan -> Masuk -> Setup usaha -> Aplikasi utama.
      home: const AlurAwal(),
    );
  }
}