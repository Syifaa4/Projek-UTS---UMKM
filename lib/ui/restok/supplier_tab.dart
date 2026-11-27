import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/services/wa_launcher.dart';
import '../../domain/models/supplier.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'form_supplier_sheet.dart';
import 'restok_view_model.dart';

/// Daftar supplier / reseller tempat kulakan, dengan tombol chat WhatsApp.
class SupplierTab extends StatelessWidget {
  const SupplierTab({super.key, required this.vm});

  final RestokViewModel vm;

  Future<void> _tambah(BuildContext context) async {
    final hasil = await showFormSupplier(context);
    if (hasil == null) return;
    vm.tambahSupplier(nama: hasil.nama, wa: hasil.wa);
  }

  Future<void> _ubah(BuildContext context, Supplier s,
      {String? judul, bool wajibWa = false}) async {
    final hasil = await showFormSupplier(context,
        awal: s, judul: judul, wajibWa: wajibWa);
    if (hasil == null) return;
    vm.ubahSupplier(s, nama: hasil.nama, wa: hasil.wa);
  }

  /// Buka chat WhatsApp. Belum ada nomor: minta diisi dulu.
  Future<void> _chat(BuildContext context, Supplier s) async {
    if (!vm.punyaWa(s)) {
      await _ubah(context, s,
          judul: 'Isi nomor WhatsApp ${s.nama}', wajibWa: true);
      return;
    }
    final ok = await bukaWa(s.wa, vm.pesanSapa(s));
    if (ok || !context.mounted) return;
    await _cadangan(context, s);
  }

  /// Cadangan bila WhatsApp tidak bisa dibuka.
  Future<void> _cadangan(BuildContext context, Supplier s) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('WhatsApp tidak bisa dibuka'),
        content: Text(
            'Pastikan WhatsApp terpasang di HP ini. Kamu juga bisa menyalin '
            'nomor ${s.nama}: +${s.wa}'),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: '+${s.wa}'));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Salin nomor'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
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

  Widget _kartu(BuildContext context, SupplierItem item) {
    final c = context.dg;
    final s = item.supplier;
    final punyaWa = vm.punyaWa(s);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(
              warna: c.accent,
              ukuran: 44,
              child: Icon(Icons.storefront_outlined,
                  color: c.accent, size: 22)),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.nama,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(punyaWa ? '+${s.wa}' : 'Nomor WhatsApp belum diisi',
                  style: TextStyle(
                      fontSize: 12,
                      color: punyaWa ? c.textSecondary : c.warning)),
              Text('Dipakai ${item.dipakai} produk',
                  style: TextStyle(color: c.textSecondary, fontSize: 12)),
            ]),
          ),
          IconButton(
            tooltip: 'Hapus',
            icon: Icon(Icons.delete_outline, color: c.textSecondary),
            onPressed: () => _hapus(context, item),
          ),
        ]),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Row(children: [
            Expanded(
              flex: 3,
              child: punyaWa
                  ? FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: c.masuk,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _chat(context, s),
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: const Text('Chat WhatsApp'),
                    )
                  : OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44)),
                      onPressed: () => _chat(context, s),
                      icon: const Icon(Icons.add_call, size: 18),
                      label: const Text('Isi nomor WA'),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => _ubah(context, s),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Ubah'),
              ),
            ),
          ]),
        ),
      ]),
    );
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
            child: Text(
                'Tempat kamu kulakan. Ketuk Chat untuk langsung menghubungi lewat WhatsApp.',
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
              child: _kartu(context, item),
            ),
      ],
    );
  }
}