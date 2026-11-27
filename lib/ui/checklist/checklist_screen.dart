import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/riwayat_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../data/services/wa_launcher.dart';
import '../../domain/models/pesanan_restok.dart';
import '../../domain/models/supplier.dart';
import '../../domain/pesan_wa.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../restok/form_supplier_sheet.dart';
import 'checklist_view_model.dart';

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  late final ChecklistViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ChecklistViewModel(
      pesanan: context.read<PesananRepository>(),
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
    super.dispose();
  }

  void _centang(PesananRestok p, bool? nilai) {
    final pesan = _vm.toggle(p, nilai ?? false);
    if (pesan == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  /// Memastikan supplier pesanan ini punya nomor WhatsApp. Jika belum,
  /// pengguna diminta mengisinya dulu (form), lalu disimpan ke produk.
  Future<Supplier?> _pastikanKontak(PesananRestok o) async {
    final produkRepo = context.read<ProdukRepository>();
    final supplierRepo = context.read<SupplierRepository>();
    final p = produkRepo.cari(o.produkId);
    final ada = supplierRepo.cari(p?.supplierId ?? '');
    if (ada != null && ada.wa.isNotEmpty) return ada;

    final hasil = await showFormSupplier(
      context,
      awal: ada,
      judul: 'Isi nomor WhatsApp supplier',
      wajibWa: true,
    );
    if (hasil == null) return null;
    if (ada == null) {
      final baru =
          Supplier(id: supplierRepo.idBaru(), nama: hasil.nama, wa: hasil.wa);
      supplierRepo.tambah(baru);
      if (p != null) produkRepo.perbarui(p.copyWith(supplierId: baru.id));
      return baru;
    }
    final diperbarui = ada.copyWith(nama: hasil.nama, wa: hasil.wa);
    supplierRepo.perbarui(diperbarui);
    return diperbarui;
  }

  Future<void> _pesanWa(PesananRestok o) async {
    final pesananRepo = context.read<PesananRepository>();
    final namaUsaha = context.read<ProfilRepository>().pengaturan.namaUsaha;

    final sp = await _pastikanKontak(o);
    if (sp == null || !mounted) return;

    final pesan = pesanRestok(
      namaUsaha: namaUsaha,
      namaSupplier: sp.nama,
      item: [ItemPesan(nama: o.namaProduk, qty: o.qty, satuan: o.satuan)],
    );
    final ok = await bukaWa(sp.wa, pesan);
    if (!mounted) return;
    if (ok) {
      pesananRepo.tandaiWaDibuka(o.id);
    } else {
      await _pesanManual(pesan);
    }
  }

  /// Cadangan bila WhatsApp tidak bisa dibuka: tampilkan pesan untuk disalin.
  Future<void> _pesanManual(String pesan) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('WhatsApp tidak bisa dibuka'),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Salin pesan ini lalu kirim sendiri ke supplier:'),
              const SizedBox(height: 10),
              SelectableText(pesan),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: pesan));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Salin pesan'),
          ),
        ],
      ),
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
    final belum = _vm.belumSelesai;
    final selesai = _vm.selesai;
    final bolehPesan = context.watch<ProfilRepository>().izin.putuskanRestok;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        Text(
          'Kirim pesanan ke supplier lewat WhatsApp. Setelah barang tiba, centang: stok bertambah dan uang keluar tercatat otomatis.',
          style: TextStyle(color: c.textSecondary, height: 1.4),
        ),
        const SizedBox(height: 16),
        SectionTitle('Belum selesai',
            ikon: Icons.pending_actions_outlined,
            trailing: Pill('${belum.length}', warna: c.warning)),
        const SizedBox(height: 8),
        if (belum.isEmpty)
          GlassCard(
            child: Row(children: [
              Icon(Icons.celebration_outlined, color: c.masuk),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Tidak ada pesanan yang menunggu.',
                    style: TextStyle(color: c.textSecondary)),
              ),
            ]),
          )
        else
          for (final p in belum)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ItemPesanan(
                pesanan: p,
                onChanged: (v) => _centang(p, v),
                onPesanWa: bolehPesan ? () => _pesanWa(p) : null,
              ),
            ),
        const SizedBox(height: 16),
        SectionTitle('Selesai',
            ikon: Icons.task_alt,
            trailing: Pill('${selesai.length}', warna: c.masuk)),
        const SizedBox(height: 8),
        if (selesai.isEmpty)
          Text('Belum ada pesanan yang selesai.',
              style: TextStyle(color: c.textSecondary))
        else
          for (final p in selesai)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ItemPesanan(pesanan: p, onChanged: (v) => _centang(p, v)),
            ),
      ],
    );
  }
}

class _ItemPesanan extends StatelessWidget {
  const _ItemPesanan({
    required this.pesanan,
    required this.onChanged,
    this.onPesanWa,
  });

  final PesananRestok pesanan;
  final ValueChanged<bool?> onChanged;

  /// null = tombol WhatsApp tidak ditampilkan (staf / pesanan selesai).
  final VoidCallback? onPesanWa;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final selesai = pesanan.selesai;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: Column(children: [
          CheckboxListTile(
            value: selesai,
            onChanged: onChanged,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
            activeColor: c.masuk,
            secondary: FotoProduk(
              fotoId: context
                  .read<ProdukRepository>()
                  .cari(pesanan.produkId)
                  ?.fotoUtama,
              ukuran: 44,
            ),
            title: Text(
              pesanan.namaProduk,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                decoration: selesai ? TextDecoration.lineThrough : null,
                color: selesai ? c.textSecondary : c.textPrimary,
              ),
            ),
            subtitle: Text(
              '${pesanan.qty} ${pesanan.satuan} · ${pesanan.supplier}\n'
              '${rp(pesanan.total)} · ${tglPendek(pesanan.tanggal)}',
              style:
                  TextStyle(color: c.textSecondary, fontSize: 12, height: 1.4),
            ),
            isThreeLine: true,
          ),
          if (!selesai && onPesanWa != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: onPesanWa,
                    icon: const Icon(Icons.chat_outlined, size: 18),
                    label: Text(pesanan.waDibuka
                        ? 'Kirim ulang via WhatsApp'
                        : 'Pesan via WhatsApp'),
                  ),
                ),
                if (pesanan.waDibuka) ...[
                  const SizedBox(width: 10),
                  Pill('WA dibuka', warna: c.masuk, ikon: Icons.check),
                ],
              ]),
            ),
        ]),
      ),
    );
  }
}