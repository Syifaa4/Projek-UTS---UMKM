import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/format_tanggal.dart';
import '../../domain/models/transaksi.dart';
import '../../domain/struk.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';

/// Menampilkan struk dalam lembar bawah.
///
/// - [simpan] diisi  : mode PERIKSA. Pengguna melihat rincian + tanggal dulu;
///   data baru tersimpan saat menekan "Simpan", lalu lembar berubah jadi
///   struk yang sudah tersimpan. [simpan] mengembalikan struk tersimpan.
/// - [simpan] null   : hanya melihat rincian (mis. dari Riwayat).
Future<void> tampilkanBill(
  BuildContext context, {
  required Transaksi bill,
  required String namaUsaha,
  Transaksi? Function()? simpan,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _BillSheet(bill: bill, namaUsaha: namaUsaha, simpan: simpan),
  );
}

class _BillSheet extends StatefulWidget {
  const _BillSheet(
      {required this.bill, required this.namaUsaha, required this.simpan});

  final Transaksi bill;
  final String namaUsaha;
  final Transaksi? Function()? simpan;

  @override
  State<_BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends State<_BillSheet> {
  late Transaksi _bill = widget.bill;
  late bool _periksa = widget.simpan != null;
  bool _baruTersimpan = false;
  bool _disalin = false;

  void _simpanSekarang() {
    final hasil = widget.simpan!();
    if (hasil == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _bill = hasil;
      _periksa = false;
      _baruTersimpan = true;
    });
  }

  Future<void> _salin() async {
    await Clipboard.setData(
        ClipboardData(text: teksStruk(_bill, widget.namaUsaha)));
    if (mounted) setState(() => _disalin = true);
  }

  Widget _garis(BuildContext context) {
    final warna = context.dg.textSecondary.withValues(alpha: 0.4);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(builder: (_, k) {
        final n = (k.maxWidth / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < n; i++)
              Container(width: 4, height: 1.5, color: warna),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final t = _bill;
    final warna = t.masuk ? c.masuk : c.keluar;
    final penjualan = t.rincian.isNotEmpty;

    final judul = _periksa
        ? 'Periksa dulu'
        : (_baruTersimpan ? 'Tersimpan' : 'Rincian transaksi');
    final ikon = _periksa
        ? Icons.fact_check_outlined
        : (_baruTersimpan ? Icons.check_circle : Icons.receipt_long_outlined);

    final catatan = _periksa
        ? (penjualan
            ? 'Stok dan saldo baru berubah setelah kamu menekan Simpan.'
            : 'Saldo baru berubah setelah kamu menekan Simpan.')
        : (_baruTersimpan
            ? (penjualan
                ? 'Sudah tersimpan. Stok dan saldo diperbarui.'
                : 'Sudah tersimpan. Saldo diperbarui.')
            : null);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Icon(ikon,
                      color: _baruTersimpan ? c.masuk : c.accent, size: 26),
                  const SizedBox(width: 10),
                  Text(judul,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900)),
                ]),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: c.bg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.cardBorder),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(widget.namaUsaha,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text(judulStruk(t),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 12,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text('${tanggalLengkap(t.tgl)} · ${jamMenit(t.tgl)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        if (t.id.isNotEmpty)
                          Text('No. ${t.id}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 12)),
                        _garis(context),
                        if (penjualan)
                          for (final r in t.rincian)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(r.nama,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w700)),
                                            Text(
                                                '${r.qty} ${r.satuan} × ${rp(r.harga)}',
                                                style: TextStyle(
                                                    color: c.textSecondary,
                                                    fontSize: 12)),
                                          ]),
                                    ),
                                    Text(rp(r.subtotal),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                  ]),
                            )
                        else
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(t.kategori,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        if (t.ket.isNotEmpty &&
                                            t.ket != t.kategori)
                                          Text(t.ket,
                                              style: TextStyle(
                                                  color: c.textSecondary,
                                                  fontSize: 12)),
                                      ]),
                                ),
                                Text(rp(t.nominal),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ]),
                        _garis(context),
                        Row(children: [
                          const Text('TOTAL',
                              style: TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 15)),
                          const Spacer(),
                          Text(rp(t.nominal),
                              style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                  color: warna)),
                        ]),
                      ]),
                ),
                if (catatan != null) ...[
                  const SizedBox(height: 10),
                  Text(catatan,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ],
                const SizedBox(height: 16),
                if (_periksa)
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16))),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Ubah lagi'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                          onPressed: _simpanSekarang,
                          child: const Text('Simpan')),
                    ),
                  ])
                else
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16))),
                        onPressed: _salin,
                        icon: Icon(_disalin ? Icons.check : Icons.copy, size: 18),
                        label: Text(_disalin ? 'Tersalin' : 'Salin struk'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Selesai')),
                    ),
                  ]),
              ]),
        ),
      ),
    );
  }
}
