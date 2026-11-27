import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/insight_repository.dart';
import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/laporan_repository.dart';
import '../../data/repositories/napas_repository.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/tabungan_repository.dart';
import '../../domain/models/insight.dart';
import '../../domain/models/rekomendasi.dart';
import '../../domain/napas_usaha.dart';
import '../../domain/tingkat_stok.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/pin_dialog.dart';
import '../input/input_screen.dart';
import '../insight/insight_screen.dart';
import '../napas/napas_screen.dart';
import '../shell/tab_nav.dart';
import '../tabungan/tabungan_screen.dart';
import 'home_view_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onGoto});

  /// Pindah tab (lihat TabAplikasi). [sub] untuk tab Restok.
  final GotoTab onGoto;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _vm;
  bool _sembunyi = false, _rincian = false;

  @override
  void initState() {
    super.initState();
    _vm = HomeViewModel(
      profil: context.read<ProfilRepository>(),
      keuangan: context.read<KeuanganRepository>(),
      produk: context.read<ProdukRepository>(),
      pesanan: context.read<PesananRepository>(),
      restok: context.read<RestokRepository>(),
      tabungan: context.read<TabunganRepository>(),
      laporan: context.read<LaporanRepository>(),
      insight: context.read<InsightRepository>(),
      napas: context.read<NapasRepository>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _snack(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _gantiPeran() async {
    if (_vm.pemilik) {
      _vm.jadiStaf();
      _snack('Mode staf aktif. Saldo dan keputusan restok disembunyikan.');
      return;
    }
    if (!_vm.punyaPin) {
      _vm.masukPemilik('');
      return;
    }
    final pin = await tampilkanDialogPin(context);
    if (pin == null || !mounted) return;
    if (_vm.masukPemilik(pin)) {
      _snack('Mode pemilik aktif.');
    } else {
      _snack('PIN salah.');
    }
  }

  /// [tab]: 0 usulan robot, 1 pesanan, 2 supplier.
  void _bukaRestok([int tab = 0]) =>
      widget.onGoto(TabAplikasi.restok, sub: tab);

  /// [tab]: 0 penjualan, 1 pengeluaran.
  void _buka(int tab) {
    Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => InputScreen(tabAwal: tab)));
  }

  void _bukaTabungan() =>
      bukaHalaman(context, 'Tabungan', const TabunganScreen());

  void _bukaInsight() => Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => InsightScreen(onAksi: _jalankanAksi)),
      );

  void _bukaNapas() => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const NapasScreen()),
      );

  void _jalankanAksi(AksiInsight a) {
    switch (a) {
      case AksiInsight.tidakAda:
        break;
      case AksiInsight.tinjauRestok:
        widget.onGoto(TabAplikasi.restok, sub: 0);
      case AksiInsight.bukaPesanan:
        widget.onGoto(TabAplikasi.restok, sub: 1);
      case AksiInsight.bukaTabungan:
        _bukaTabungan();
      case AksiInsight.tambahProduk:
        widget.onGoto(TabAplikasi.produk);
      case AksiInsight.catatPenjualan:
        widget.onGoto(TabAplikasi.catat);
      case AksiInsight.bukaNapas:
        _bukaNapas();
    }
  }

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
    final sec = TextStyle(color: c.textSecondary, fontSize: 12);
    final pemilik = _vm.pemilik;
    final tutup = _sembunyi || !pemilik;
    String t(int v) => tutup ? 'Rp ••••••' : rp(v);

    final menunggu = _vm.rekomMenunggu;
    final menipis = _vm.stokMenipis;
    final tertunda = _vm.pesananTertunda;
    final jam = _vm.terakhirRobot;
    final jamTeks = jam == null
        ? '-'
        : '${jam.hour.toString().padLeft(2, '0')}.${jam.minute.toString().padLeft(2, '0')}';
    final nama = _vm.namaDepan;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        // ------------------------------------------------ sapaan
        Muncul(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nama.isEmpty ? 'Halo!' : 'Halo, $nama',
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 4),
                Text('${_vm.namaUsaha} · ${tanggalId(DateTime.now())}',
                    style: sec),
              ]),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: _gantiPeran,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    color: c.card,
                    border: Border.all(color: c.cardBorder),
                    borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.circle, size: 9, color: pemilik ? c.masuk : c.info),
                  const SizedBox(width: 6),
                  Text(pemilik ? 'Pemilik' : 'Staf',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 4),
                  Icon(Icons.swap_horiz, size: 16, color: c.textSecondary),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // ------------------------------------------------ kartu saldo
        Muncul(
          urutan: 1,
          child: Container(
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
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text('SALDO KAS SAAT INI',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700)),
                const Spacer(),
                if (pemilik)
                  GestureDetector(
                    onTap: () => setState(() => _sembunyi = !_sembunyi),
                    child: Icon(
                        _sembunyi ? Icons.visibility_off : Icons.visibility,
                        size: 20,
                        color: Colors.white70),
                  ),
              ]),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(t(_vm.saldo),
                    style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(children: [
                  Row(children: [
                    const Icon(Icons.shield_outlined,
                        size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Kas tersedia untuk belanja',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: Colors.white)),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _rincian = !_rincian),
                      child: const Icon(Icons.info_outline,
                          size: 20, color: Colors.white70),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(t(_vm.kasTersedia),
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                      ),
                    ),
                    const Spacer(),
                    const Text('Dapat dipakai restok',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                  if (_rincian) ...[
                    const Divider(height: 22, color: Colors.white24),
                    _baris('Saldo kas', t(_vm.saldo)),
                    _baris('Batas aman kas', '- ${t(_vm.batasAman)}'),
                    _baris('Dana tabungan terkunci',
                        '- ${t(_vm.totalTabungan)}'),
                    _baris('Pesanan terencana', '- ${t(_vm.rencanaKeluar)}'),
                  ],
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),

        // ------------------------------------------------ napas usaha
        if (pemilik && _vm.adaProduk) ...[
          Muncul(urutan: 2, child: _kartuNapas(context)),
          const SizedBox(height: 14),
        ],

        // ------------------------------------------------ banner perhatian
        Muncul(urutan: 2, child: _banner(context)),
        const SizedBox(height: 14),

        // ------------------------------------------------ aksi cepat
        Muncul(urutan: 3, child: _aksiCepat(context, pemilik)),
        const SizedBox(height: 14),

        // ------------------------------------------------ ringkasan
        Muncul(
          urutan: 4,
          child: Row(children: [
            _mini(context, Icons.south_west, 'Uang masuk', t(_vm.masukHariIni),
                'Hari ini', c.masuk),
            const SizedBox(width: 8),
            _mini(context, Icons.north_east, 'Uang keluar',
                t(_vm.keluarHariIni), 'Hari ini', c.keluar),
            const SizedBox(width: 8),
            _mini(context, Icons.bar_chart, 'Untung kasar', t(_vm.untung7),
                'Pekan ini', c.isDark ? c.accent : c.warning),
          ]),
        ),
        const SizedBox(height: 14),

        if (pemilik) ...[
          Muncul(
            urutan: 5,
            child: !_vm.adaProduk
                ? _kartuMulai(context)
                : menunggu.isEmpty
                    ? _kartuAman(context)
                    : _kartuKeputusan(context, menunggu),
          ),
          const SizedBox(height: 16),
        ],

        // ------------------------------------------------ stok menipis
        Muncul(
          urutan: 6,
          child: SectionTitle('Stok cepat menipis',
              ikon: Icons.inventory_2_outlined,
              trailing: TextButton(
                  onPressed: () => widget.onGoto(TabAplikasi.produk),
                  child: const Text('Semua produk'))),
        ),
        const SizedBox(height: 10),
        if (menipis.isEmpty)
          Text('Belum ada data penjualan yang cukup.', style: sec)
        else
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: menipis.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final x = menipis[i];
                final sisa = x.hasil.sisaHariStok!;
                final tingkat = tingkatStok(x.hasil);
                final w = switch (tingkat) {
                  TingkatStok.kritis => c.keluar,
                  TingkatStok.waspada => c.warning,
                  _ => c.masuk,
                };
                final label = switch (tingkat) {
                  TingkatStok.kritis => 'Kritis',
                  TingkatStok.waspada => 'Waspada',
                  _ => 'Aman',
                };
                return SizedBox(
                  width: 236,
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    radius: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [
                          FotoProduk(fotoId: x.produk.fotoUtama, ukuran: 32),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(x.produk.nama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 6),
                          Pill(label, warna: w),
                        ]),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Sisa ${x.produk.stok} ${x.produk.satuan}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              Text('Habis ~${sisa.ceil()} hari',
                                  style: TextStyle(
                                      color: w,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700)),
                            ]),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 16),

        // ------------------------------------------------ pesanan
        Muncul(
          urutan: 7,
          child: SectionTitle('Pesanan belum diterima',
              ikon: Icons.local_shipping_outlined,
              trailing: TextButton(
                  onPressed: () => _bukaRestok(1),
                  child: const Text('Buka checklist'))),
        ),
        const SizedBox(height: 8),
        if (tertunda.isEmpty)
          Text('Semua pesanan sudah diterima.', style: sec)
        else
          for (final o in tertunda.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                radius: 20,
                child: Row(children: [
                  FotoProduk(fotoId: _vm.fotoUtama(o.produkId), ukuran: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(o.namaProduk,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800)),
                          Text('${o.qty} ${o.satuan} · ${o.supplier}',
                              style: sec),
                        ]),
                  ),
                  Pill(tutup ? 'Rp ••••' : rp(o.total), warna: c.info),
                ]),
              ),
            ),
        const SizedBox(height: 8),

        // ------------------------------------------------ tabungan
        Muncul(
          urutan: 8,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _bukaTabungan,
            child: GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dana tabungan',
                            style: TextStyle(
                                color: c.masuk,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                            _vm.jumlahTujuan == 0
                                ? 'Belum ada tujuan'
                                : '${_vm.jumlahTujuan} tujuan',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('${t(_vm.totalTabungan)} / ${t(_vm.totalTarget)}',
                            style: sec),
                      ]),
                ),
                RingProgress(
                  nilai: _vm.persenTabungan,
                  ukuran: 60,
                  tebal: 7,
                  warna: c.masuk,
                  jalur: c.chip,
                  child: Text('${(_vm.persenTabungan * 100).round()}%',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: c.textSecondary),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ------------------------------------------------ cerita
        Muncul(
          urutan: 9,
          child: GlassCard(
            padding: const EdgeInsets.all(16),
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconTile(
                  ukuran: 38,
                  warna: c.accent,
                  child: Icon(Icons.lightbulb_outline,
                      size: 20, color: c.warning)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CERITA TOKO PEKAN INI',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w800,
                              color: c.warning)),
                      const SizedBox(height: 4),
                      Text(
                          tutup
                              ? 'Ringkasan keuangan disembunyikan.'
                              : _vm.cerita,
                          style: TextStyle(
                              color: c.textSecondary, height: 1.45)),
                    ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.smart_toy_outlined, size: 14, color: c.textSecondary),
          const SizedBox(width: 6),
          Text('Robot terakhir menghitung $jamTeks',
              style: sec.copyWith(fontSize: 11)),
          TextButton(
            onPressed: () {
              final n = _vm.jalankanRobot();
              _snack('Robot selesai: $n rekomendasi baru');
            },
            child: const Text('Jalankan'),
          ),
        ]),
      ],
    );
  }

  // ------------------------------------------------------------ bagian

  /// Kartu ringkasan napas usaha; mengetuk membuka layar ramalan kas.
  Widget _kartuNapas(BuildContext context) {
    final c = context.dg;
    final n = _vm.napasUsaha;
    final (warna, label) = tampilStatusNapas(c, n.status);
    final hari = n.napasHari;
    final besar = !n.dataCukup
        ? '–'
        : (hari == null ? 'Aman' : '${hari.floor()} hari');
    final nilai = !n.dataCukup
        ? 0.0
        : (hari == null ? 1.0 : (hari / 30).clamp(0.0, 1.0).toDouble());
    final ket = !n.dataCukup
        ? 'Catat transaksi minimal $minHariData hari'
        : (hari == null
            ? 'Belum ada pengeluaran rutin tercatat'
            : 'kas cukup untuk pengeluaran rutin');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _bukaNapas,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          RingProgress(
            nilai: nilai,
            ukuran: 64,
            tebal: 7,
            warna: warna,
            jalur: c.chip,
            child: Icon(Icons.air, color: warna, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('NAPAS USAHA',
                      style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 11,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(besar,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900)),
                  Text(ket,
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ]),
          ),
          Pill(label, warna: warna),
          Icon(Icons.chevron_right, color: c.textSecondary),
        ]),
      ),
    );
  }

  /// Banner pil: ringkasan peringatan, membuka layar Insight.
  Widget _banner(BuildContext context) {
    final c = context.dg;
    final daftar = _vm.perluPerhatian;
    final ada = daftar.isNotEmpty;
    final penting = daftar.any((i) => i.tingkat == TingkatInsight.penting);
    final warna = !ada ? c.masuk : (penting ? c.keluar : c.warning);

    return InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: _bukaInsight,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            warna.withValues(alpha: 0.20),
            warna.withValues(alpha: 0.05),
          ]),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: warna.withValues(alpha: 0.28)),
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.card, shape: BoxShape.circle),
            child: Icon(
                ada
                    ? Icons.notifications_active_outlined
                    : Icons.check_circle_outline,
                color: warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                      ada ? '${daftar.length} hal perlu perhatian' : 'Semua aman',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  Text(
                      ada
                          ? daftar.first.judul
                          : 'Tidak ada yang perlu ditindak sekarang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ]),
          ),
          Icon(Icons.arrow_forward, color: warna),
        ]),
      ),
    );
  }

  /// Chip aksi cepat berwarna pastel (menggulir ke samping).
  Widget _aksiCepat(BuildContext context, bool pemilik) {
    final c = context.dg;
    Widget chip(IconData ikon, String label, Color warna, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(32),
            onTap: onTap,
            child: Container(
              height: 56,
              padding: const EdgeInsets.fromLTRB(8, 0, 18, 0),
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration:
                      BoxDecoration(color: c.card, shape: BoxShape.circle),
                  child: Icon(ikon, size: 20, color: warna),
                ),
                const SizedBox(width: 10),
                Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        );

    return SizedBox(
      height: 56,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        chip(Icons.point_of_sale, 'Catat penjualan', c.accent, () => _buka(0)),
        chip(Icons.payments_outlined, 'Pengeluaran', c.keluar, () => _buka(1)),
        chip(Icons.local_shipping_outlined, 'Restok',
            const Color(0xFF7C5CFF), () => _bukaRestok()),
        if (pemilik)
          chip(Icons.savings_outlined, 'Tabungan', c.masuk, _bukaTabungan),
      ]),
    );
  }

  Widget _kartuAman(BuildContext context) {
    final c = context.dg;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Image.asset('assets/images/growth.png',
            height: 56,
            errorBuilder: (_, _, _) =>
                Icon(Icons.check_circle_outline, size: 40, color: c.masuk)),
        const SizedBox(width: 12),
        const Expanded(
          child: Text('Tidak ada keputusan tertunda. Semua stok aman.',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _kartuKeputusan(BuildContext context, List<Rekomendasi> menunggu) {
    final c = context.dg;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(
              warna: c.accent,
              child: Icon(Icons.priority_high, color: c.warning)),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Perlu keputusan Anda',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
          Pill('${menunggu.length} barang', warna: c.keluar),
        ]),
        const SizedBox(height: 10),
        Text(
            '${menunggu.map((r) => _vm.namaProduk(r.produkId)).take(2).join(' dan ')} perlu dipesan. Rekomendasi sudah dicocokkan dengan kas belanja Anda.',
            style: TextStyle(color: c.textSecondary, height: 1.4)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: c.chip, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(Icons.circle, size: 9, color: c.keluar),
            const SizedBox(width: 8),
            const Text('Estimasi biaya',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const Spacer(),
            Text(rp(_vm.estimasiBiaya),
                style: TextStyle(fontWeight: FontWeight.w800, color: c.info)),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _bukaRestok(),
          icon: const Icon(Icons.arrow_forward, size: 18),
          label: const Text('Tinjau restok sekarang'),
        ),
      ]),
    );
  }

  Widget _baris(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(v,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: Colors.white)),
        ]),
      );

  /// Kartu sambutan untuk usaha baru yang belum punya produk.
  Widget _kartuMulai(BuildContext context) {
    final c = context.dg;
    Widget langkah(String no, String teks) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: c.accent,
              child: Text(no,
                  style: TextStyle(
                      color: c.onAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(teks, style: const TextStyle(height: 1.3))),
          ]),
        );
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Usaha kamu sudah siap! 🎉',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Tiga langkah supaya DAGIRA mulai membantu:',
            style: TextStyle(color: c.textSecondary)),
        langkah('1', 'Tambahkan produk dagangan kamu'),
        langkah('2', 'Catat penjualan dan pengeluaran harian'),
        langkah('3', 'Robot menghitung kapan harus restok'),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => widget.onGoto(TabAplikasi.produk),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Mulai dari produk'),
        ),
      ]),
    );
  }

  Widget _mini(BuildContext context, IconData ikon, String judul, String nilai,
      String ket, Color warna) {
    final c = context.dg;
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        radius: 22,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(ikon, size: 15, color: warna),
            const SizedBox(width: 4),
            Expanded(
              child: Text(judul,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: warna, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(nilai,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: warna)),
          ),
          Text(ket, style: TextStyle(color: c.textSecondary, fontSize: 11)),
        ]),
      ),
    );
  }
}