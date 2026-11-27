import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../domain/models/produk.dart';
import '../../domain/tingkat_stok.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'daftar_produk_view_model.dart';
import 'produk_form_screen.dart';

class DaftarProdukScreen extends StatefulWidget {
  const DaftarProdukScreen({super.key});

  @override
  State<DaftarProdukScreen> createState() => _DaftarProdukScreenState();
}

class _DaftarProdukScreenState extends State<DaftarProdukScreen> {
  late final DaftarProdukViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = DaftarProdukViewModel(
      produk: context.read<ProdukRepository>(),
      supplier: context.read<SupplierRepository>(),
      restok: context.read<RestokRepository>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _bukaForm([Produk? p]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ProdukFormScreen(awal: p)),
    );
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
    final izin = context.watch<ProfilRepository>().izin;

    if (_vm.kosong) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconTile(
                warna: c.accent,
                ukuran: 72,
                child: Icon(Icons.inventory_2_outlined,
                    size: 34, color: c.accent)),
            const SizedBox(height: 16),
            const Text('Belum ada produk',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
                izin.kelolaProduk
                    ? 'Tambahkan barang atau jasa yang kamu jual. Bebas: makanan, fashion, kerajinan, apa saja.'
                    : 'Produk ditambahkan oleh pemilik usaha.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, height: 1.4)),
            if (izin.kelolaProduk) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                style:
                    FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                onPressed: _bukaForm,
                icon: const Icon(Icons.add),
                label: const Text('Tambah produk pertama'),
              ),
            ],
          ]),
        ),
      );
    }

    final daftar = _vm.produkTampil;
    final aktif = _vm.kategoriAktif;

    Widget chip(String label, bool terpilih, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            showCheckmark: false,
            selected: terpilih,
            selectedColor: c.accent,
            label: Text(label),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: terpilih ? c.onAccent : c.textPrimary,
            ),
            onSelected: (_) => onTap(),
          ),
        );

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: SegmentedButton<FilterStok>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: c.accent,
            selectedForegroundColor: c.onAccent,
          ),
          segments: [
            ButtonSegment(
                value: FilterStok.semua,
                label: Text('Semua (${_vm.jumlah(FilterStok.semua)})')),
            ButtonSegment(
                value: FilterStok.menipis,
                label: Text('Menipis (${_vm.jumlah(FilterStok.menipis)})')),
            ButtonSegment(
                value: FilterStok.aman,
                label: Text('Aman (${_vm.jumlah(FilterStok.aman)})')),
          ],
          selected: {_vm.filter},
          onSelectionChanged: (s) => _vm.pilihFilter(s.first),
        ),
      ),
      SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
          children: [
            chip('Semua', aktif == null, () => _vm.pilihKategori(null)),
            for (final k in _vm.kategori)
              chip(k, aktif == k, () => _vm.pilihKategori(k)),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 16, 4),
        child: Row(children: [
          Expanded(
            child: Text(
                '${daftar.length} produk${aktif == null ? '' : ' · $aktif'}',
                style: TextStyle(color: c.textSecondary, fontSize: 12)),
          ),
          if (izin.kelolaProduk)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16)),
              onPressed: _bukaForm,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah'),
            ),
        ]),
      ),
      Expanded(
        child: daftar.isEmpty
            ? Center(
                child: Text('Tidak ada produk pada filter ini.',
                    style: TextStyle(color: c.textSecondary)))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                itemCount: daftar.length,
                itemBuilder: (context, i) {
                  final p = daftar[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: izin.kelolaProduk ? () => _bukaForm(p) : null,
                      child: _KartuProduk(
                        produk: p,
                        supplier: _vm.namaSupplier(p),
                        tingkat: _vm.statusStok(p),
                        lihatBeli: izin.lihatHargaBeli,
                        bisaUbah: izin.kelolaProduk,
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}

class _KartuProduk extends StatelessWidget {
  const _KartuProduk({
    required this.produk,
    required this.supplier,
    required this.tingkat,
    required this.lihatBeli,
    required this.bisaUbah,
  });

  final Produk produk;
  final String supplier;
  final TingkatStok tingkat;
  final bool lihatBeli;
  final bool bisaUbah;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final (label, warna, ikon) = switch (tingkat) {
      TingkatStok.kritis => ('Kritis', c.keluar, Icons.error_outline),
      TingkatStok.waspada =>
        ('Waspada', c.warning, Icons.warning_amber_rounded),
      TingkatStok.aman => ('Aman', c.masuk, Icons.check_circle_outline),
      TingkatStok.belumAda =>
        ('Baru', c.textSecondary, Icons.hourglass_empty),
    };
    final harga = lihatBeli
        ? 'Jual ${rp(produk.hargaJual)} · Beli ${rp(produk.hargaBeli)}'
        : 'Jual ${rp(produk.hargaJual)}';
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        FotoProduk(fotoId: produk.fotoUtama, ukuran: 52),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(produk.nama,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(harga,
                style: TextStyle(color: c.textSecondary, fontSize: 12)),
            Text('Stok ${produk.stok} ${produk.satuan} · $supplier',
                style: TextStyle(color: c.textSecondary, fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Pill(label, warna: warna, ikon: ikon),
          if (bisaUbah) ...[
            const SizedBox(height: 6),
            Icon(Icons.edit_outlined, size: 16, color: c.textSecondary),
          ],
        ]),
      ]),
    );
  }
}