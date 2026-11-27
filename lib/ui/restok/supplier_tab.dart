import 'package:flutter/material.dart';

import '../../domain/models/supplier.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'form_supplier_sheet.dart';
import 'restok_view_model.dart';

/// Daftar supplier / reseller tempat kulakan + nomor WhatsApp-nya.
class SupplierTab extends StatelessWidget {
  const SupplierTab({super.key, required this.vm});

  final RestokViewModel vm;

  Future<void> _tambah(BuildContext context) async {
    final hasil = await showFormSupplier(context);
    if (hasil == null) return;
    vm.tambahSupplier(nama: hasil.nama, wa: hasil.wa);
  }

  Future<void> _ubah(BuildContext context, Supplier s) async {
    final hasil = await showFormSupplier(context, awal: s);
    if (hasil == null) return;
    vm.ubahSupplier(s, nama: hasil.nama, wa: hasil.wa);
  }

  Future<void> _hapus(BuildContext context, SupplierItem s) async {
    final alasan = vm.alasanTidakBisaHapus(s);
    if (alasan != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(alasan)));
      return;
    }
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus ${s.supplier.nama}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin == true) vm.hapusSupplier(s.supplier);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;

    if (!vm.bolehKelolaSupplier) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text('Supplier dikelola oleh pemilik usaha.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.textSecondary)),
        ),
      );
    }

    final daftar = vm.daftarSupplier;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        Row(children: [
          Expanded(
            child: Text('Tempat kamu kulakan. Nomor WhatsApp dipakai untuk memesan.',
                style: TextStyle(color: c.textSecondary, height: 1.4)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: () => _tambah(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Tambah'),
          ),
        ]),
        const SizedBox(height: 12),
        if (daftar.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Icon(Icons.storefront_outlined, color: c.accent, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    'Belum ada supplier. Tambahkan supaya pesanan restok bisa dikirim lewat WhatsApp.',
                    style: TextStyle(color: c.textSecondary, height: 1.4)),
              ),
            ]),
          )
        else
          for (final item in daftar)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _ubah(context, item.supplier),
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Row(children: [
                    IconTile(
                        warna: c.accent,
                        ukuran: 44,
                        child: Icon(Icons.storefront_outlined,
                            color: c.accent, size: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.supplier.nama,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            Text(
                                item.supplier.wa.isEmpty
                                    ? 'Nomor WhatsApp belum diisi'
                                    : '+${item.supplier.wa}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: item.supplier.wa.isEmpty
                                        ? c.warning
                                        : c.textSecondary)),
                            Text('Dipakai ${item.dipakai} produk',
                                style: TextStyle(
                                    color: c.textSecondary, fontSize: 12)),
                          ]),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      icon:
                          Icon(Icons.delete_outline, color: c.textSecondary),
                      onPressed: () => _hapus(context, item),
                    ),
                  ]),
                ),
              ),
            ),
      ],
    );
  }
}