import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class NavItem {
  const NavItem(this.ikon, this.ikonAktif, this.label, {this.badge = 0});

  final IconData ikon;
  final IconData ikonAktif;
  final String label;

  /// Angka kecil di pojok ikon; 0 = tidak tampil.
  final int badge;
}

/// Bilah navigasi melayang berbentuk pil. Tab aktif menampilkan ikon + label.
class NavMelayang extends StatelessWidget {
  const NavMelayang({
    super.key,
    required this.index,
    required this.onTap,
    required this.item,
  });

  final int index;
  final ValueChanged<int> onTap;
  final List<NavItem> item;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    // Ukuran bilah dikunci agar tidak melebar saat "Teks lebih besar" aktif.
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 1,
      maxScaleFactor: 1,
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: c.cardBorder),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF003882)
                  .withValues(alpha: c.isDark ? 0.45 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < item.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                _TabNav(
                  data: item[i],
                  aktif: i == index,
                  onTap: () => onTap(i),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _TabNav extends StatelessWidget {
  const _TabNav({required this.data, required this.aktif, required this.onTap});

  final NavItem data;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    Widget ikon = Icon(
      aktif ? data.ikonAktif : data.ikon,
      size: 24,
      color: aktif ? c.onAccent : c.textSecondary,
    );
    if (data.badge > 0) {
      ikon = Badge(
        label: Text(data.badge > 99 ? '99+' : '${data.badge}'),
        child: ikon,
      );
    }

    return Semantics(
      button: true,
      selected: aktif,
      label: data.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 48,
          constraints: const BoxConstraints(minWidth: 48),
          padding: EdgeInsets.symmetric(horizontal: aktif ? 16 : 12),
          decoration: BoxDecoration(
            color: aktif ? c.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ikon,
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: aktif
                    ? Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(data.label,
                            maxLines: 1,
                            style: TextStyle(
                                color: c.onAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}