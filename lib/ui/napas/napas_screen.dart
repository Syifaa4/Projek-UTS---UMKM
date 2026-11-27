import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/napas_repository.dart';
import '../../domain/napas_usaha.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'napas_view_model.dart';

/// Warna dan label status napas (dipakai juga oleh Beranda).
(Color, String) tampilStatusNapas(DagiraColors c, StatusNapas s) =>
    switch (s) {
      StatusNapas.kritis => (c.keluar, 'Kritis'),
      StatusNapas.waspada => (c.warning, 'Waspada'),
      StatusNapas.aman => (c.masuk, 'Aman'),
      StatusNapas.belumCukupData => (c.textSecondary, 'Belum cukup data'),
    };

/// Napas usaha + ramalan kas 14 hari + simulasi restok.
class NapasScreen extends StatefulWidget {
  const NapasScreen({super.key});

  @override
  State<NapasScreen> createState() => _NapasScreenState();
}

class _NapasScreenState extends State<NapasScreen> {
  late final NapasViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = NapasViewModel(napas: context.read<NapasRepository>());
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Napas Usaha')),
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
            Text('Napas usaha hanya bisa dilihat pemilik. Pindah ke mode pemilik di menu Profil.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.45)),
          ]),
        ),
      );
    }

    final n = _vm.aktif;
    if (!n.dataCukup) return _kurangData(context, n);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        _kartuUtama(context, n),
        const SizedBox(height: 14),
        _kartuGrafik(context),
        const SizedBox(height: 14),
        _kartuRata(context, n),
        const SizedBox(height: 14),
        _kartuSimulasi(context),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
              'Perkiraan kasar dari rata-rata $jendelaHari hari terakhir, bukan jaminan. '
              'Belanja stok dihitung dari pesanan yang berjalan dan usulan robot; '
              'belanja stok berikutnya belum termasuk.',
              style: TextStyle(
                  color: c.textSecondary, fontSize: 11, height: 1.45)),
        ),
      ],
    );
  }

  Widget _kurangData(BuildContext context, HasilNapas n) {
    final c = context.dg;
    final nilai = (n.hariData / minHariData).clamp(0.0, 1.0).toDouble();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            RingProgress(
              nilai: nilai,
              ukuran: 96,
              tebal: 9,
              warna: c.accent,
              jalur: c.chip,
              child: Text('${n.hariData}/$minHariData',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 16),
            const Text('Data belum cukup untuk meramal',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
                'Catat penjualan atau pengeluaran minimal $minHariData hari berbeda. '
                'Setelah itu DAGIRA menghitung berapa hari kas kamu bertahan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.45)),
          ]),
        ),
      ],
    );
  }

  Widget _kartuUtama(BuildContext context, HasilNapas n) {
    final c = context.dg;
    final (warna, label) = tampilStatusNapas(c, n.status);
    final hari = n.napasHari;
    final nilai =
        hari == null ? 1.0 : (hari / 30).clamp(0.0, 1.0).toDouble();

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          RingProgress(
            nilai: nilai,
            ukuran: 96,
            tebal: 9,
            warna: warna,
            jalur: c.chip,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(hari == null ? 'Aman' : '${hari.floor()}',
                  style: TextStyle(
                      fontSize: hari == null ? 18 : 28,
                      fontWeight: FontWeight.w900,
                      color: warna)),
              if (hari != null)
                Text('hari',
                    style: TextStyle(color: c.textSecondary, fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(
                      child: Text('Napas usaha',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    Pill(label, warna: warna),
                  ]),
                  const SizedBox(height: 6),
                  Text(_vm.kesimpulan,
                      style: TextStyle(
                          color: c.textSecondary, height: 1.4, fontSize: 13)),
                ]),
          ),
        ]),
        const SizedBox(height: 12),
        Text(
            'Napas usaha = berapa hari kas cukup menutup pengeluaran rutin kalau tidak ada penjualan.',
            style:
                TextStyle(color: c.textSecondary, fontSize: 11, height: 1.4)),
      ]),
    );
  }

  Widget _kartuGrafik(BuildContext context) {
    final c = context.dg;
    final dasar = _vm.dasar;
    final tampilSkenario = _vm.simulasi && _vm.adaUsulan;
    final skenario = _vm.skenario;
    final aktif = _vm.aktif;

    Widget legenda(Color warna, String teks) => Row(children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: warna, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(teks, style: TextStyle(color: c.textSecondary, fontSize: 11)),
        ]);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle('Ramalan kas $horizonHari hari',
            ikon: Icons.show_chart),
        const SizedBox(height: 12),
        Semantics(
          label: 'Grafik ramalan kas $horizonHari hari. '
              '${aktif.saldoMin == null ? '' : 'Kas terendah ${rp(aktif.saldoMin!)}.'}',
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(
              painter: _GrafikKas(
                dasar: dasar.ramalan,
                skenario: tampilSkenario ? skenario.ramalan : null,
                batasAman: dasar.batasAman,
                warnaDasar: c.accent,
                warnaSkenario: const Color(0xFF7C5CFF),
                warnaGaris: c.textSecondary.withValues(alpha: 0.35),
                warnaBahaya: c.keluar,
                warnaBatas: c.warning,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Hari ini',
              style: TextStyle(color: c.textSecondary, fontSize: 11)),
          Text('+${horizonHari ~/ 2} hari',
              style: TextStyle(color: c.textSecondary, fontSize: 11)),
          Text('+$horizonHari hari',
              style: TextStyle(color: c.textSecondary, fontSize: 11)),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 6, children: [
          legenda(c.accent, 'Kas diperkirakan'),
          if (tampilSkenario)
            legenda(const Color(0xFF7C5CFF), 'Jika usulan disetujui'),
          if (dasar.batasAman > 0) legenda(c.warning, 'Batas aman'),
        ]),
        if (aktif.saldoMin != null) ...[
          const SizedBox(height: 10),
          Text(
              'Kas terendah ${rp(aktif.saldoMin!)} pada hari ke-${aktif.hariSaldoMin ?? 0}.',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      ]),
    );
  }

  Widget _kartuRata(BuildContext context, HasilNapas n) {
    final c = context.dg;
    Widget kolom(String judul, int nilai, Color warna, {String? ket}) =>
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(judul,
                style: TextStyle(color: c.textSecondary, fontSize: 11)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(rp(nilai),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: warna)),
            ),
            if (ket != null)
              Text(ket, style: TextStyle(color: c.textSecondary, fontSize: 10)),
          ]),
        );

    final net = n.netHarian.round();
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Kebiasaan per hari', ikon: Icons.insights_outlined),
        const SizedBox(height: 12),
        Row(children: [
          kolom('Uang masuk', n.rataMasuk.round(), c.masuk),
          const SizedBox(width: 8),
          kolom('Pengeluaran rutin', n.rataKeluar.round(), c.keluar,
              ket: 'di luar belanja stok'),
          const SizedBox(width: 8),
          kolom('Arus bersih', net, net >= 0 ? c.masuk : c.keluar),
        ]),
      ]),
    );
  }

  Widget _kartuSimulasi(BuildContext context) {
    final c = context.dg;
    final teks = _vm.kesimpulanSimulasi;
    final bahaya = _vm.skenario.hariHabis != null;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
          secondary: const Icon(Icons.science_outlined),
          title: const Text('Simulasi restok',
              style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(_vm.adaUsulan
              ? 'Anggap semua usulan robot disetujui: ${_vm.jumlahUsulan} barang · ${rp(_vm.totalUsulan)}'
              : 'Belum ada usulan restok dari robot.'),
          value: _vm.simulasi && _vm.adaUsulan,
          onChanged: _vm.adaUsulan ? _vm.setSimulasi : null,
        ),
        if (_vm.simulasi && teks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
            child: Text(teks,
                style: TextStyle(
                    color: bahaya ? c.keluar : c.textSecondary,
                    fontWeight: bahaya ? FontWeight.w700 : FontWeight.w500,
                    height: 1.4,
                    fontSize: 13)),
          ),
      ]),
    );
  }
}

/// Grafik garis sederhana (tanpa paket tambahan).
class _GrafikKas extends CustomPainter {
  _GrafikKas({
    required this.dasar,
    required this.skenario,
    required this.batasAman,
    required this.warnaDasar,
    required this.warnaSkenario,
    required this.warnaGaris,
    required this.warnaBahaya,
    required this.warnaBatas,
  });

  final List<TitikKas> dasar;
  final List<TitikKas>? skenario;
  final int batasAman;
  final Color warnaDasar, warnaSkenario, warnaGaris, warnaBahaya, warnaBatas;

  void _putus(Canvas canvas, Offset a, Offset b, Paint p) {
    const panjang = 6.0, jeda = 5.0;
    final total = (b - a).distance;
    if (total == 0) return;
    final arah = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      canvas.drawLine(a + arah * d, a + arah * math.min(d + panjang, total), p);
      d += panjang + jeda;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (dasar.length < 2) return;
    final semua = [...dasar, ...?skenario];
    var minY = semua.map((e) => e.saldo).reduce(math.min);
    var maxY = semua.map((e) => e.saldo).reduce(math.max);
    minY = math.min(minY, 0);
    maxY = math.max(maxY, math.max(batasAman, 1));
    final pad = (maxY - minY) * 0.08;
    final lo = minY - pad, hi = maxY + pad;
    final hariMaks = dasar.last.hari;

    double x(int h) => h / hariMaks * size.width;
    double y(int v) => size.height - (v - lo) / (hi - lo) * size.height;

    // Garis nol dan batas aman.
    final nol = Paint()
      ..color = warnaBahaya.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    if (lo < 0 && hi > 0) {
      canvas.drawLine(Offset(0, y(0)), Offset(size.width, y(0)), nol);
    }
    if (batasAman > 0) {
      _putus(
        canvas,
        Offset(0, y(batasAman)),
        Offset(size.width, y(batasAman)),
        Paint()
          ..color = warnaBatas
          ..strokeWidth = 1.4,
      );
    }
    final dasarGaris = Paint()
      ..color = warnaGaris
      ..strokeWidth = 1;
    canvas.drawLine(
        Offset(0, size.height), Offset(size.width, size.height), dasarGaris);

    // Isian lembut di bawah garis utama.
    final isi = Path()..moveTo(x(dasar.first.hari), size.height);
    for (final t in dasar) {
      isi.lineTo(x(t.hari), y(t.saldo));
    }
    isi
      ..lineTo(x(dasar.last.hari), size.height)
      ..close();
    canvas.drawPath(
      isi,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            warnaDasar.withValues(alpha: 0.25),
            warnaDasar.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    void garis(List<TitikKas> data, Color warna) {
      final p = Path()..moveTo(x(data.first.hari), y(data.first.saldo));
      for (final t in data.skip(1)) {
        p.lineTo(x(t.hari), y(t.saldo));
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = warna
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      final akhir = data.last;
      canvas.drawCircle(
          Offset(x(akhir.hari), y(akhir.saldo)), 4.5, Paint()..color = warna);
    }

    garis(dasar, warnaDasar);
    final s = skenario;
    if (s != null && s.length > 1) garis(s, warnaSkenario);
  }

  @override
  bool shouldRepaint(covariant _GrafikKas old) => true;
}