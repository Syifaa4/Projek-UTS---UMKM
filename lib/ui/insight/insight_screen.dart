import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/insight_repository.dart';
import '../../domain/models/insight.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'insight_view_model.dart';

/// Layar Insight lengkap. [onAksi] dipanggil setelah layar ini ditutup,
/// supaya perpindahan tab/halaman terlihat jelas.
class InsightScreen extends StatefulWidget {
  const InsightScreen({super.key, required this.onAksi});

  final ValueChanged<AksiInsight> onAksi;

  @override
  State<InsightScreen> createState() => _InsightScreenState();
}

class _InsightScreenState extends State<InsightScreen> {
  late final InsightViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = InsightViewModel(insight: context.read<InsightRepository>());
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _aksi(AksiInsight a) {
    Navigator.pop(context);
    widget.onAksi(a);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insight')),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => AsyncBody(
          isLoading: _vm.isLoading,
          error: _vm.error,
          onRetry: _vm.load,
          child: _isi(context),
        ),
      ),
    );
  }

  Widget _isi(BuildContext context) {
    final c = context.dg;
    final perlu = _vm.perluPerhatian;
    final kabar = _vm.kabar;
    final tips = _vm.tips;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
      children: [
        SectionTitle('Perlu perhatian',
            ikon: Icons.notifications_active_outlined,
            trailing: Pill('${perlu.length}',
                warna: perlu.isEmpty ? c.masuk : c.keluar)),
        const SizedBox(height: 8),
        if (perlu.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(14),
            radius: 18,
            child: Row(children: [
              Icon(Icons.check_circle_outline, color: c.masuk),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Semua aman. Tidak ada yang perlu ditindak sekarang.',
                    style: TextStyle(color: c.textSecondary)),
              ),
            ]),
          )
        else
          for (final i in perlu)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KartuInsight(insight: i, onAksi: _aksi),
            ),
        if (kabar.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionTitle('Kabar', ikon: Icons.campaign_outlined),
          const SizedBox(height: 8),
          for (final i in kabar)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KartuInsight(insight: i, onAksi: _aksi),
            ),
        ],
        if (tips.isNotEmpty) ...[
          const SizedBox(height: 10),
          const SectionTitle('Tips usaha', ikon: Icons.lightbulb_outline),
          const SizedBox(height: 8),
          for (final i in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KartuInsight(insight: i, onAksi: _aksi),
            ),
        ],
      ],
    );
  }
}

String? _labelAksi(AksiInsight a) => switch (a) {
      AksiInsight.tidakAda => null,
      AksiInsight.tinjauRestok => 'Tinjau restok',
      AksiInsight.bukaPesanan => 'Buka checklist',
      AksiInsight.bukaTabungan => 'Lihat tabungan',
      AksiInsight.tambahProduk => 'Tambah produk',
      AksiInsight.catatPenjualan => 'Catat penjualan',
      AksiInsight.bukaNapas => 'Lihat napas usaha',
    };

/// Satu kartu kabar/peringatan. Dipakai di Beranda dan layar Insight.
class KartuInsight extends StatelessWidget {
  const KartuInsight({super.key, required this.insight, required this.onAksi});

  final Insight insight;
  final ValueChanged<AksiInsight> onAksi;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final warna = switch (insight.tingkat) {
      TingkatInsight.penting => c.keluar,
      TingkatInsight.perhatian => c.warning,
      TingkatInsight.info => c.info,
    };
    final ikon = switch (insight.jenis) {
      JenisInsight.stok => Icons.inventory_2_outlined,
      JenisInsight.kas => Icons.account_balance_wallet_outlined,
      JenisInsight.pesanan => Icons.local_shipping_outlined,
      JenisInsight.tabungan => Icons.savings_outlined,
      JenisInsight.omzet => Icons.trending_up,
      JenisInsight.mulai => Icons.rocket_launch_outlined,
      JenisInsight.tips => Icons.lightbulb_outline,
    };
    final label = _labelAksi(insight.aksi);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconTile(
            warna: warna,
            ukuran: 40,
            child: Icon(ikon, color: warna, size: 22)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(insight.judul,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(insight.isi,
                style: TextStyle(
                    color: c.textSecondary, fontSize: 12, height: 1.4)),
            if (label != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.only(top: 6),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: c.accent,
                  ),
                  onPressed: () => onAksi(insight.aksi),
                  child: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}