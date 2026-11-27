import 'dart:typed_data'; // BARU

import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // BARU

import '../../../data/repositories/produk_repository.dart'; // BARU
import '../../../domain/format_rupiah.dart';
import '../theme/app_theme.dart';

/// 1500000 -> "Rp 1.500.000"
String rp(num v) => formatRupiah(v);

/// Gaya kolom isian seragam (dipakai TextField di seluruh aplikasi).
InputDecoration dekorasi(
  BuildContext context,
  String label, {
  String? prefix,
  String? hint,
  String? error,
}) {
  final c = context.dg;
  OutlineInputBorder garis(Color warna, [double lebar = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: warna, width: lebar),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefix,
    errorText: error,
    filled: true,
    fillColor: c.chip,
    border: garis(c.cardBorder),
    enabledBorder: garis(c.cardBorder),
    focusedBorder: garis(c.accent, 2),
  );
}

/// Label kecil berwarna, mis. jumlah barang atau status stok.
class Pill extends StatelessWidget {
  const Pill(this.teks, {super.key, required this.warna, this.ikon});

  final String teks;
  final Color warna;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (ikon != null) ...[
          Icon(ikon, size: 14, color: warna),
          const SizedBox(width: 4),
        ],
        Text(teks,
            style: TextStyle(
                color: warna, fontSize: 12, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

/// Judul bagian dengan ikon di kiri dan (opsional) aksi di kanan.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.judul, {super.key, this.ikon, this.trailing});

  final String judul;
  final IconData? ikon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Row(children: [
      if (ikon != null) ...[
        Icon(ikon, size: 20, color: c.textSecondary),
        const SizedBox(width: 8),
      ],
      Expanded(
        child: Text(judul,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: c.textPrimary)),
      ),
      ?trailing,
    ]);
  }
}

/// Lingkaran progres (mis. persen tabungan) dengan isi di tengah.
class RingProgress extends StatelessWidget {
  const RingProgress({
    super.key,
    required this.nilai,
    required this.ukuran,
    required this.tebal,
    required this.warna,
    required this.jalur,
    this.child,
  });

  /// 0.0 sampai 1.0
  final double nilai;
  final double ukuran;
  final double tebal;
  final Color warna;
  final Color jalur;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: 1,
            strokeWidth: tebal,
            color: jalur,
          ),
        ),
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: nilai.clamp(0.0, 1.0),
            strokeWidth: tebal,
            color: warna,
            backgroundColor: Colors.transparent,
          ),
        ),
        ?child,
      ]),
    );
  }
}

/// Tab berbentuk chip (mis. Penjualan | Pengeluaran | Omzet saja).
class ChipTabs extends StatelessWidget {
  const ChipTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: ChoiceChip(
            showCheckmark: false,
            selected: i == index,
            label: SizedBox(
              width: double.infinity,
              child: Text(labels[i],
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis),
            ),
            onSelected: (_) => onChanged(i),
          ),
        ),
      ],
    ]);
  }
}

/// Kotak ikon/emoji berlatar warna lembut (di kiri kartu).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.warna,
    required this.child,
    this.ukuran = 44,
  });

  final Color warna;
  final Widget child;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(ukuran * 0.3),
      ),
      child: child,
    );
  }
}

/// Tombol bulat kecil (+ / -). [onTap] null = nonaktif.
/// [utama] true = diisi warna aksen (untuk tombol tambah).
Widget tombolBulat(
  BuildContext context,
  IconData ikon,
  VoidCallback? onTap, {
  bool utama = false,
}) {
  final c = context.dg;
  final aktif = onTap != null;
  final latar = utama && aktif ? c.accent : c.chip;
  final warnaIkon = utama && aktif
      ? c.onAccent
      : (aktif ? c.textPrimary : c.textSecondary.withValues(alpha: 0.5));
  return Material(
    color: latar,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(ikon, size: 20, color: warnaIkon),
      ),
    ),
  );
}

const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _hari = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

/// 2026-11-19 -> "Kamis, 19 November 2026"
String tanggalId(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// 2026-11-19 -> "19 Nov"
String tglPendek(DateTime d) =>
    '${d.day} ${_bulan[d.month - 1].substring(0, 3)}';

/// Animasi muncul halus (memudar + naik sedikit). [urutan] membuat
/// beberapa kartu muncul bergantian, tiap urutan terlambat 70 ms.
class Muncul extends StatefulWidget {
  const Muncul({super.key, required this.child, this.urutan = 0});

  final Widget child;
  final int urutan;

  @override
  State<Muncul> createState() => _MunculState();
}

class _MunculState extends State<Muncul> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late final Animation<double> _kurva =
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(Duration(milliseconds: 70 * widget.urutan), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _kurva,
      child: AnimatedBuilder(
        animation: _kurva,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, 14 * (1 - _kurva.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

// BARU ------------------------------------------------------------------
/// Foto utama produk. Tanpa foto: ikon kotak netral.
class FotoProduk extends StatelessWidget {
  const FotoProduk({super.key, required this.fotoId, this.ukuran = 48});

  final String? fotoId;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final radius = BorderRadius.circular(ukuran * 0.3);
    final kosong = Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: c.accent.withValues(alpha: 0.18),
        borderRadius: radius,
      ),
      child: Icon(Icons.inventory_2_outlined,
          size: ukuran * 0.5, color: c.accent),
    );
    final id = fotoId;
    if (id == null) return kosong;

    final repo = context.read<ProdukRepository>();
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: FutureBuilder<Uint8List?>(
          initialData: repo.fotoSegera(id),
          future: repo.ambilFoto(id),
          builder: (_, snap) {
            final b = snap.data;
            if (b == null) return kosong;
            return Image.memory(
              b,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              cacheWidth: (ukuran * 3).round(),
              errorBuilder: (_, _, _) => kosong,
            );
          },
        ),
      ),
    );
  }
}