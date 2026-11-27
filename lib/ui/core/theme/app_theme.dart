import 'package:flutter/material.dart';

class DagiraColors extends ThemeExtension<DagiraColors> {
  const DagiraColors({
    required this.bg,
    required this.card,
    required this.cardBorder,
    required this.brand,
    required this.onBrand,
    required this.accent,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.masuk,
    required this.keluar,
    required this.warning,
    required this.chip,
    required this.info,
    required this.isDark,
  });

  final Color bg, card, cardBorder, brand, onBrand, accent, onAccent;
  final Color textPrimary, textSecondary, masuk, keluar, warning, chip, info;
  final bool isDark;

  /// Palet biru: kartu putih di atas latar biru muda.
  static const terang = DagiraColors(
    bg: Color(0xFFF2F6FF),
    card: Colors.white,
    cardBorder: Color(0xFFDCE6F7),
    brand: Color(0xFF1B4FD8),
    onBrand: Colors.white,
    accent: Color(0xFF2F6BFF),
    onAccent: Colors.white,
    textPrimary: Color(0xFF0F1E3D),
    textSecondary: Color(0xFF5A6B8C),
    masuk: Color(0xFF12A36B),
    keluar: Color(0xFFE5484D),
    warning: Color(0xFFC77700),
    chip: Color(0xFFE9F0FF),
    info: Color(0xFF0284C7),
    isDark: false,
  );

  static const gelap = DagiraColors(
    bg: Color(0xFF0A1226),
    card: Color(0xFF131F3D),
    cardBorder: Color(0x24FFFFFF),
    brand: Color(0xFF1E3A8A),
    onBrand: Colors.white,
    accent: Color(0xFF5B9BFF),
    onAccent: Color(0xFF06143A),
    textPrimary: Color(0xFFEAF1FF),
    textSecondary: Color(0xFFA9B8D6),
    masuk: Color(0xFF4ADE9B),
    keluar: Color(0xFFFF8A8A),
    warning: Color(0xFFF5C451),
    chip: Color(0xFF1C2B52),
    info: Color(0xFF7DD3FC),
    isDark: true,
  );

  @override
  DagiraColors copyWith() => this;

  @override
  DagiraColors lerp(ThemeExtension<DagiraColors>? other, double t) =>
      t < 0.5 ? this : (other as DagiraColors? ?? this);
}

extension DagiraContext on BuildContext {
  DagiraColors get dg => Theme.of(this).extension<DagiraColors>()!;
}

class AppTheme {
  static ThemeData get terang => _bangun(DagiraColors.terang, Brightness.light);
  static ThemeData get gelap => _bangun(DagiraColors.gelap, Brightness.dark);

  static ThemeData _bangun(DagiraColors c, Brightness b) {
    final terang = b == Brightness.light;
    final skema = ColorScheme.fromSeed(
      seedColor: c.brand,
      brightness: b,
      primary: terang ? c.brand : c.accent,
      onPrimary: terang ? Colors.white : c.onAccent,
      secondary: c.accent,
      surface: c.card,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: skema,
      scaffoldBackgroundColor: Colors.transparent,
      extensions: [c],
      textTheme: ThemeData(brightness: b).textTheme.apply(
            bodyColor: c.textPrimary,
            displayColor: c.textPrimary,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: c.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          minimumSize: const Size.fromHeight(52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: c.accent,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              color: s.contains(WidgetState.selected)
                  ? c.onAccent
                  : c.textSecondary,
            )),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary)),
      ),
    );
  }
}