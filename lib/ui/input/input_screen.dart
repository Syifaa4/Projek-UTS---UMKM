import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/riwayat_repository.dart';
import '../../domain/format_tanggal.dart';
import '../../domain/izin.dart';
import '../../domain/models/transaksi.dart';
import '../../domain/tanggal.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/ribuan_formatter.dart';
import 'bill_sheet.dart';
import 'input_view_model.dart';

/// Halaman Catat. [tabAwal]: 0 penjualan, 1 pengeluaran, 2 omzet saja,
/// 3 riwayat. [onGoto] (opsional) untuk pindah tab utama, mis. ke Produk.
class InputScreen extends StatefulWidget {
  const InputScreen({super.key, this.tabAwal = 0, this.onGoto});
  final int tabAwal;
  final ValueChanged<int>? onGoto;

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  late final InputViewModel _vm;
  late int _tab = widget.tabAwal;
  final _nominal = TextEditingController();
  final _ket = TextEditingController();
  final _omzet = TextEditingController();
  String? _kategori, _errNominal, _errOmzet;

  @override
  void initState() {
    super.initState();
    _vm = InputViewModel(
      produk: context.read<ProdukRepository>(),
      keuangan: context.read<KeuanganRepository>(),
      restok: context.read<RestokRepository>(),
      riwayat: context.read<RiwayatRepository>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    _nominal.dispose();
    _ket.dispose();
    _omzet.dispose();
    super.dispose();
  }

  String get _namaUsaha =>
      context.read<ProfilRepository>().pengaturan.namaUsaha;

  void _snack(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  @override
  Widget build(BuildContext context) {
    final izin = context.watch<ProfilRepository>().izin;
    return Scaffold(
      appBar: AppBar(title: const Text('Catat')),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => AsyncBody(
          isLoading: _vm.isLoading,
          error: _vm.error,
          onRetry: _vm.load,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: ChipTabs(
                labels: const ['Jual', 'Keluar', 'Omzet', 'Riwayat'],
                index: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
            ),
            Expanded(
              child: switch (_tab) {
                0 => _penjualan(context),
                1 => _pengeluaran(context, izin),
                2 => _omzetSaja(context),
                _ => _riwayat(context, izin),
              },
            ),
          ]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ penjualan

  Widget _penjualan(BuildContext context) {
    final c = context.dg;
    final list = _vm.produkAktif;

    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconTile(
                warna: c.accent,
                ukuran: 72,
                child: Icon(Icons.shopping_basket_outlined,
                    size: 34, color: c.accent)),
            const SizedBox(height: 16),
            const Text('Belum ada produk untuk dijual',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Tambahkan produk dulu, lalu penjualan bisa dicatat di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.4)),
            if (widget.onGoto != null) ...[
              const SizedBox(height: 18),
              FilledButton(
                style:
                    FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                onPressed: () => widget.onGoto!(1),
                child: const Text('Ke menu Produk'),
              ),
            ],
          ]),
        ),
      );
    }

    return Column(children: [
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 184),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final p = list[i];
            final q = _vm.qty(p.id);
            return GlassCard(
              padding: const EdgeInsets.all(12),
              radius: 22,
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  // DIUBAH: sebelumnya IconTile(... Text(p.emoji ...))
                  FotoProduk(fotoId: p.fotoUtama, ukuran: 44),
                  const Spacer(),
                  if (q > 0) Pill('$q', warna: c.accent),
                ]),
                const SizedBox(height: 8),
                Text(p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                Text(rp(p.hargaJual),
                    style: TextStyle(
                        color: c.isDark ? c.accent : c.brand,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
                Text('Stok ${p.stok} ${p.satuan}',
                    style: TextStyle(color: c.textSecondary, fontSize: 11)),
                const Spacer(),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  tombolBulat(context, Icons.remove,
                      q > 0 ? () => _vm.ubahQty(p, -1) : null),
                  Text('$q',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: q > 0 ? c.textPrimary : c.textSecondary)),
                  tombolBulat(context, Icons.add, () {
                    final pesan = _vm.ubahQty(p, 1);
                    if (pesan != null) _snack(pesan);
                  }, utama: true),
                ]),
              ]),
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        child: GlassCard(
          blur: true,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${_vm.jumlahItem} item dipilih',
                    style: TextStyle(color: c.textSecondary, fontSize: 12)),
                Text(rp(_vm.total),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ]),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: _vm.jumlahItem == 0
                  ? null
                  : () {
                      final draft = _vm.draftPenjualan();
                      if (draft == null) return;
                      tampilkanBill(context,
                          bill: draft,
                          namaUsaha: _namaUsaha,
                          simpan: _vm.simpanPenjualan);
                    },
              child: const Text('Periksa & simpan'),
            ),
          ]),
        ),
      ),
    ]);
  }

  // ---------------------------------------------------------- pengeluaran

  Widget _pengeluaran(BuildContext context, Izin izin) {
    final c = context.dg;

    if (!izin.catatPengeluaran) {
      return _terkunci(context,
          'Pengeluaran hanya bisa dicatat oleh pemilik. Pindah ke mode pemilik di menu Profil.');
    }

    final tebakan = InputViewModel.tebakKategori(_ket.text);
    final terpilih = _kategori ?? tebakan;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Catat uang keluar',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            TextField(
              controller: _nominal,
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanFormatter()],
              onChanged: (_) => setState(() => _errNominal = null),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              decoration: dekorasi(context, 'Nominal',
                  prefix: 'Rp ', hint: '0', error: _errNominal),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final n in [10000, 25000, 50000, 100000])
                ActionChip(
                    label: Text(rp(n)),
                    onPressed: () => setState(() {
                          _nominal.text = ribuan(n);
                          _errNominal = null;
                        })),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: _ket,
              onChanged: (_) => setState(() => _kategori = null),
              decoration: dekorasi(context, 'Keterangan',
                  hint: 'Contoh: beli bensin antar pesanan'),
            ),
            const SizedBox(height: 12),
            if (tebakan != null && _kategori == null)
              Row(children: [
                Icon(Icons.auto_awesome, size: 16, color: c.accent),
                const SizedBox(width: 6),
                Expanded(
                    child: Text('Ditebak: $tebakan. Sudah pas?',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600))),
                TextButton(
                    onPressed: () => setState(() => _kategori = tebakan),
                    child: const Text('Ya')),
              ]),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final k in InputViewModel.kategoriPengeluaran)
                ChoiceChip(
                    label: Text(k),
                    selected: terpilih == k,
                    onSelected: (_) => setState(() => _kategori = k)),
            ]),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final n = angkaDari(_nominal.text);
                if (n <= 0) {
                  setState(() => _errNominal = 'Isi nominal pengeluaran');
                  return;
                }
                final kat = terpilih ?? 'Lainnya';
                final ket = _ket.text.trim();
                tampilkanBill(
                  context,
                  bill: _vm.draftPengeluaran(n, kat, ket),
                  namaUsaha: _namaUsaha,
                  simpan: () {
                    final t = _vm.simpanPengeluaran(n, kat, ket);
                    setState(() {
                      _nominal.clear();
                      _ket.clear();
                      _kategori = null;
                      _errNominal = null;
                    });
                    return t;
                  },
                );
              },
              child: const Text('Periksa & simpan'),
            ),
          ]),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- omzet

  Widget _omzetSaja(BuildContext context) {
    final c = context.dg;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Totalan akhir hari',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                'Cocok kalau sedang sibuk dan hanya mencatat omzet harian. Stok tidak berubah.',
                style: TextStyle(color: c.textSecondary, height: 1.4)),
            const SizedBox(height: 14),
            TextField(
              controller: _omzet,
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanFormatter()],
              onChanged: (_) => setState(() => _errOmzet = null),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              decoration: dekorasi(context, 'Omzet hari ini',
                  prefix: 'Rp ', hint: '0', error: _errOmzet),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final n = angkaDari(_omzet.text);
                if (n <= 0) {
                  setState(() => _errOmzet = 'Isi nominal omzet');
                  return;
                }
                tampilkanBill(
                  context,
                  bill: _vm.draftOmzet(n),
                  namaUsaha: _namaUsaha,
                  simpan: () {
                    final t = _vm.simpanOmzet(n);
                    setState(() {
                      _omzet.clear();
                      _errOmzet = null;
                    });
                    return t;
                  },
                );
              },
              child: const Text('Periksa & simpan'),
            ),
          ]),
        ),
      ],
    );
  }

  // -------------------------------------------------------------- riwayat

  Widget _riwayat(BuildContext context, Izin izin) {
    final c = context.dg;
    final daftar = _vm.riwayatTransaksi(semuaJenis: izin.catatPengeluaran);

    if (daftar.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconTile(
                warna: c.accent,
                ukuran: 72,
                child: Icon(Icons.receipt_long_outlined,
                    size: 34, color: c.accent)),
            const SizedBox(height: 16),
            const Text('Belum ada transaksi',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Penjualan dan pengeluaran yang kamu simpan akan tercatat di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.4)),
          ]),
        ),
      );
    }

    final item = <Widget>[];
    DateTime? hariTerakhir;
    for (final t in daftar) {
      if (hariTerakhir == null || !hariSama(hariTerakhir, t.tgl)) {
        hariTerakhir = t.tgl;
        item.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
          child: Text(labelHari(t.tgl),
              style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5)),
        ));
      }
      item.add(_barisRiwayat(context, t));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: item,
    );
  }

  Widget _barisRiwayat(BuildContext context, Transaksi t) {
    final c = context.dg;
    final warna = t.masuk ? c.masuk : c.keluar;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            tampilkanBill(context, bill: t, namaUsaha: _namaUsaha),
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          radius: 18,
          child: Row(children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: warna.withValues(alpha: 0.14),
              child: Icon(t.masuk ? Icons.south_west : Icons.north_east,
                  size: 18, color: warna),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.kategori,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${jamMenit(t.tgl)} · ${t.ket}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            TextStyle(color: c.textSecondary, fontSize: 12)),
                  ]),
            ),
            Text('${t.masuk ? '+' : '-'}${rp(t.nominal)}',
                style: TextStyle(fontWeight: FontWeight.w800, color: warna)),
          ]),
        ),
      ),
    );
  }

  Widget _terkunci(BuildContext context, String pesan) {
    final c = context.dg;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconTile(
              warna: c.accent,
              ukuran: 72,
              child: Icon(Icons.lock_outline, size: 34, color: c.accent)),
          const SizedBox(height: 16),
          Text(pesan,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.textSecondary, height: 1.45)),
        ]),
      ),
    );
  }
}