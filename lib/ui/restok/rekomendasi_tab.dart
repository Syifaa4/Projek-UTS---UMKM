import 'package:flutter/material.dart';

import '../../domain/models/produk.dart';
import '../../domain/models/rekomendasi.dart';
import '../../domain/models/supplier.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import 'restok_view_model.dart';

const _alasanTolak = [
  'Stok masih cukup',
  'Kas belum cukup',
  'Mau ganti supplier',
  'Lainnya',
];

/// Usulan restok dari robot. Pemilik yang memutuskan.
class RekomendasiTab extends StatelessWidget {
  const RekomendasiTab({
    super.key,
    required this.vm,
    required this.keDaftarPesanan,
  });

  final RestokViewModel vm;

  /// Dipanggil setelah usulan disetujui, supaya pengguna langsung ke tab Pesanan.
  final VoidCallback keDaftarPesanan;

  void _snack(BuildContext context, String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _tolak(BuildContext context, UsulanItem u) async {
    final alasan = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Kenapa ditolak?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ),
          for (final a in _alasanTolak)
            ListTile(title: Text(a), onTap: () => Navigator.pop(ctx, a)),
        ]),
      ),
    );
    if (alasan == null || !context.mounted) return;
    vm.tolak(u, alasan);
    _snack(context, 'Usulan ditolak. Tidak diusulkan lagi untuk sementara.');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final boleh = vm.bolehPutuskan;
    final usulan = vm.usulan;
    final ditolak = vm.ditolak;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        Row(children: [
          Expanded(
            child: Text('Robot menyiapkan usulan. Kamu yang memutuskan.',
                style: TextStyle(color: c.textSecondary, height: 1.4)),
          ),
          if (boleh)
            TextButton.icon(
              onPressed: () {
                final n = vm.hitungUlang();
                _snack(context,
                    n == 0 ? 'Belum ada usulan baru.' : '$n usulan baru.');
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Hitung ulang'),
            ),
        ]),
        const SizedBox(height: 12),
        if (usulan.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Icon(Icons.check_circle_outline, color: c.masuk, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    'Belum ada usulan. Robot menyiapkannya saat stok mulai menipis dan data penjualan sudah cukup (minimal 3 hari).',
                    style: TextStyle(color: c.textSecondary, height: 1.4)),
              ),
            ]),
          )
        else
          for (final u in usulan)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _KartuUsulan(
                rekom: u.rekom,
                produk: u.produk,
                supplier: u.supplier,
                kasTersedia: vm.kasTersedia,
                boleh: boleh,
                onKurang: () => vm.kurangi(u),
                onTambah: () => vm.tambah(u),
                onTolak: () => _tolak(context, u),
                onSetuju: () {
                  final o = vm.setujui(u);
                  if (o == null) return;
                  _snack(context,
                      'Disetujui. Kirim pesanan ke supplier lewat tab Pesanan.');
                  keDaftarPesanan();
                },
              ),
            ),
        if (ditolak.isNotEmpty) ...[
          const SizedBox(height: 8),
          SectionTitle('Ditolak', ikon: Icons.block_outlined),
          const SizedBox(height: 8),
          for (final r in ditolak)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                radius: 18,
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(vm.namaProduk(r.produkId),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          Text(r.alasan ?? '',
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 12)),
                        ]),
                  ),
                  if (boleh)
                    TextButton(
                        onPressed: () => vm.pulihkan(r),
                        child: const Text('Pulihkan')),
                ]),
              ),
            ),
        ],
      ],
    );
  }
}

class _KartuUsulan extends StatelessWidget {
  const _KartuUsulan({
    required this.rekom,
    required this.produk,
    required this.supplier,
    required this.kasTersedia,
    required this.boleh,
    required this.onKurang,
    required this.onTambah,
    required this.onTolak,
    required this.onSetuju,
  });

  final Rekomendasi rekom;
  final Produk produk;
  final Supplier? supplier;
  final int kasTersedia;
  final bool boleh;
  final VoidCallback onKurang, onTambah, onTolak, onSetuju;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final kelipatan = produk.kelipatan < 1 ? 1 : produk.kelipatan;
    final melebihiKas = rekom.total > kasTersedia;
    final sisa = rekom.sisaHari;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          FotoProduk(fotoId: produk.fotoUtama, ukuran: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(produk.nama,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  Text(
                      'Stok ${produk.stok} ${produk.satuan} · cukup ±${sisa.toStringAsFixed(1)} hari',
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ]),
          ),
          if (rekom.lonjakan) Pill('Melonjak', warna: c.warning),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          const Text('Jumlah dipesan',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          if (boleh)
            tombolBulat(
                context, Icons.remove, rekom.qty > kelipatan ? onKurang : null),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('${rekom.qty} ${produk.satuan}',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          if (boleh) tombolBulat(context, Icons.add, onTambah, utama: true),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: c.chip, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Row(children: [
              const Text('Perkiraan biaya', style: TextStyle(fontSize: 13)),
              const Spacer(),
              Text(rp(rekom.total),
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: melebihiKas ? c.keluar : c.info)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              const Text('Supplier', style: TextStyle(fontSize: 13)),
              const Spacer(),
              Text(
                  supplier == null
                      ? 'Belum diisi'
                      : (supplier!.wa.isEmpty
                          ? '${supplier!.nama} (tanpa nomor)'
                          : supplier!.nama),
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: (supplier == null || supplier!.wa.isEmpty)
                          ? c.warning
                          : c.textPrimary)),
            ]),
          ]),
        ),
        if (melebihiKas) ...[
          const SizedBox(height: 8),
          Text(
              'Melebihi kas belanja tersedia (${rp(kasTersedia < 0 ? 0 : kasTersedia)}). Kurangi jumlah atau tambah kas.',
              style: TextStyle(
                  color: c.keluar, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 14),
        if (boleh)
          Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16))),
                onPressed: onTolak,
                child: const Text('Tolak'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                onPressed: onSetuju,
                child: const Text('Setujui'),
              ),
            ),
          ])
        else
          Text('Menunggu keputusan pemilik.',
              style: TextStyle(color: c.textSecondary, fontSize: 12)),
      ]),
    );
  }
}