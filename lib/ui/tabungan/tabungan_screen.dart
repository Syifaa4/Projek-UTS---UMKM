import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/tabungan_repository.dart';
import '../../domain/models/tujuan.dart';
import '../../domain/saran_tabungan.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'tabungan_view_model.dart';
import 'tujuan_detail_screen.dart';
import 'tujuan_form_screen.dart';

/// Tabungan: banyak pos catatan (listrik, sewa, umrah, dll).
/// Murni catatan alokasi; uangnya tetap di tanganmu.
class TabunganScreen extends StatefulWidget {
  const TabunganScreen({super.key});

  @override
  State<TabunganScreen> createState() => _TabunganScreenState();
}

class _TabunganScreenState extends State<TabunganScreen> {
  late final TabunganViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = TabunganViewModel(
      tabungan: context.read<TabunganRepository>(),
      keuangan: context.read<KeuanganRepository>(),
      profil: context.read<ProfilRepository>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _buat() => Navigator.push(context,
      MaterialPageRoute<void>(builder: (_) => const TujuanFormScreen()));

  void _buka(Tujuan t) => Navigator.push(context,
      MaterialPageRoute<void>(builder: (_) => TujuanDetailScreen(id: t.id)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => AsyncBody(
        isLoading: _vm.isLoading,
        error: _vm.error,
        onRetry: _vm.load,
        child: _isi(context),
      ),
    );
  }

  Widget _isi(BuildContext context) {
    final c = context.dg;

    if (!_vm.bolehLihat) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconTile(
                warna: c.accent,
                ukuran: 72,
                child: Icon(Icons.lock_outline, size: 34, color: c.accent)),
            const SizedBox(height: 16),
            Text('Tabungan hanya bisa dilihat pemilik. Pindah ke mode pemilik di menu Profil.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.45)),
          ]),
        ),
      );
    }

    final daftar = _vm.daftar;
    final filter = _vm.filter;

    Widget chip(String label, String? nilai) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            showCheckmark: false,
            selected: filter == nilai,
            selectedColor: c.accent,
            label: Text(label),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: filter == nilai ? c.onAccent : c.textPrimary,
            ),
            onSelected: (_) => _vm.pilihFilter(nilai),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.brand, c.accent],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: c.brand.withValues(alpha: 0.30),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TOTAL DANA TERSIMPAN',
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(rp(_vm.totalTerkumpul),
                  style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Colors.white)),
            ),
            if (_vm.totalTarget > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _vm.persen,
                  minHeight: 8,
                  backgroundColor: Colors.white24,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text('dari target ${rp(_vm.totalTarget)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(children: [
                Row(children: [
                  const Expanded(
                    child: Text('Bisa dialokasikan lagi',
                        style: TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                  Text(rp(_vm.bisaDialokasikan),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 8),
                const Text(
                    'Hanya catatan. Uangnya tetap di kas usahamu, tapi tidak dipakai untuk usulan restok.',
                    style: TextStyle(
                        color: Colors.white70, fontSize: 11, height: 1.4)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          chip('Semua', null),
          chip('Usaha', 'Usaha'),
          chip('Pribadi', 'Pribadi'),
          const Spacer(),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14)),
            onPressed: _buat,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Pos baru'),
          ),
        ]),
        const SizedBox(height: 12),
        if (daftar.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              IconTile(
                  warna: c.accent,
                  ukuran: 64,
                  child:
                      Icon(Icons.savings_outlined, size: 30, color: c.accent)),
              const SizedBox(height: 12),
              Text(
                  filter == null
                      ? 'Belum ada pos tabungan'
                      : 'Belum ada pos $filter',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                  'Buat pos untuk listrik, sewa, dana darurat, umrah, atau apa pun yang ingin kamu sisihkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textSecondary, height: 1.4)),
            ]),
          )
        else
          for (final t in daftar)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _buka(t),
                child: KartuTujuan(tujuan: t),
              ),
            ),
      ],
    );
  }
}

/// Kartu satu pos tabungan (dipakai di daftar).
class KartuTujuan extends StatelessWidget {
  const KartuTujuan({super.key, required this.tujuan});

  final Tujuan tujuan;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final t = tujuan;
    final tercapai = t.target > 0 && t.terkumpul >= t.target;
    final nilai =
        t.target == 0 ? 0.0 : (t.terkumpul / t.target).clamp(0.0, 1.0).toDouble();
    final sisa = sisaHariTenggat(t);
    final saran = saranSisih(t);

    String? infoTenggat;
    if (sisa != null && !tercapai) {
      infoTenggat = sisa < 0
          ? 'Tenggat ${tglPendek(t.tenggat!)} sudah lewat'
          : (sisa == 0
              ? 'Tenggat hari ini'
              : 'Tenggat ${tglPendek(t.tenggat!)} · sisa $sisa hari');
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(
              warna: c.accent,
              child: Text(t.emoji, style: const TextStyle(fontSize: 24))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.nama,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  Text('Pos ${t.jenis}',
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ]),
          ),
          if (tercapai)
            Pill('Tercapai', warna: c.masuk, ikon: Icons.check)
          else
            Text('${(nilai * 100).round()}%',
                style: TextStyle(
                    fontWeight: FontWeight.w900, color: c.accent, fontSize: 16)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: nilai,
            minHeight: 8,
            backgroundColor: c.chip,
            color: tercapai ? c.masuk : c.accent,
          ),
        ),
        const SizedBox(height: 8),
        Text('${rp(t.terkumpul)} / ${rp(t.target)}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        if (infoTenggat != null)
          Text(infoTenggat,
              style: TextStyle(
                  color: (sisa ?? 0) < 0 ? c.keluar : c.textSecondary,
                  fontSize: 12)),
        if (saran != null)
          Text(
              'Sisihkan ±${rp(saran.nominal)} per ${saran.perMinggu ? 'minggu' : 'hari'}',
              style: TextStyle(
                  color: c.accent, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}