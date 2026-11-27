import 'package:flutter/material.dart';

import '../../domain/hitung_modal.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/ribuan_formatter.dart';
import 'hitung_modal_view_model.dart';

/// Hitung modal (HPP) per satuan. Mengembalikan [PakaiModal] bila
/// pengguna menekan "Pakai modal ini", atau null bila kembali.
class HitungModalScreen extends StatefulWidget {
  const HitungModalScreen({super.key, this.namaProduk = '', this.satuan = ''});

  final String namaProduk;
  final String satuan;

  @override
  State<HitungModalScreen> createState() => _HitungModalScreenState();
}

class _HitungModalScreenState extends State<HitungModalScreen> {
  late final HitungModalViewModel _vm;
  late final TextEditingController _jumlah;

  @override
  void initState() {
    super.initState();
    _vm = HitungModalViewModel();
    _vm.load();
    _jumlah = TextEditingController(text: '${_vm.jumlahJadi}');
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _vm.dispose();
    super.dispose();
  }

  String get _unit => widget.satuan.trim().isEmpty
      ? _vm.jenis.satuanBawaan
      : widget.satuan.trim();

  @override
  Widget build(BuildContext context) {
    final judul = widget.namaProduk.trim().isEmpty
        ? 'Hitung modal'
        : 'Modal ${widget.namaProduk.trim()}';
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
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
    final h = _vm.hasil;
    final alasan = _vm.alasanBelumBisa;

    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // ------------------------------------------------ jenis
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final j in JenisModal.values)
                ChoiceChip(
                  showCheckmark: false,
                  selected: _vm.jenis == j,
                  selectedColor: c.accent,
                  label: Text(j.judul),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _vm.jenis == j ? c.onAccent : c.textPrimary,
                  ),
                  onSelected: (_) => _vm.pilihJenis(j),
                ),
            ]),
            const SizedBox(height: 10),
            Text(_vm.jenis.penjelasan,
                style: TextStyle(color: c.textSecondary, height: 1.4)),
            const SizedBox(height: 16),

            // ------------------------------------------------ komponen
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('Biaya', ikon: Icons.receipt_long),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _vm.baris.length; i++)
                      _baris(context, i, _vm.baris[i]),
                    TextButton.icon(
                      onPressed: _vm.tambahBaris,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah biaya'),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _jumlah,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [RibuanFormatter()],
                      onChanged: (v) => _vm.setJumlah(angkaDari(v)),
                      decoration:
                          dekorasi(context, _vm.jenis.labelJumlah, hint: '1'),
                    ),
                  ]),
            ),
            const SizedBox(height: 14),

            // ------------------------------------------------ hasil
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.brand, c.accent],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MODAL PER ${_unit.toUpperCase()}',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                          h.jumlahKomponen == 0 || h.jumlahJadi < 1
                              ? '–'
                              : rp(h.modalPerUnit),
                          style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                    ),
                    if (h.jumlahKomponen > 0 && h.jumlahJadi >= 1) ...[
                      const SizedBox(height: 6),
                      Text(
                          'Total biaya ${rp(h.modalTotal)} ÷ ${h.jumlahJadi} $_unit',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ],
                    if (h.tanpaHarga.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(children: [
                          const Icon(Icons.warning_amber_rounded,
                              size: 18, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                                'Belum ada harga: ${h.tanpaHarga.join(', ')}. '
                                'Modal akan terlalu rendah kalau dibiarkan.',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    height: 1.35)),
                          ),
                        ]),
                      ),
                    ],
                  ]),
            ),
            const SizedBox(height: 14),

            // ------------------------------------------------ saran harga
            if (h.modalPerUnit > 0 && h.jumlahJadi >= 1)
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Saran harga jual',
                          ikon: Icons.sell_outlined),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, children: [
                        for (final p in HitungModalViewModel.pilihanMarkup)
                          ChoiceChip(
                            showCheckmark: false,
                            selected: _vm.markup == p,
                            selectedColor: c.accent,
                            label: Text('Untung $p%'),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              color:
                                  _vm.markup == p ? c.onAccent : c.textPrimary,
                            ),
                            onSelected: (_) => _vm.setMarkup(p),
                          ),
                      ]),
                      const SizedBox(height: 12),
                      Text(rp(_vm.saranHarga),
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(
                          'Untung ${rp(_vm.untungSaran)} per $_unit'
                          '${_vm.markupSaran == null ? '' : ' (${_vm.markupSaran}% dari modal)'}',
                          style: TextStyle(
                              color: c.masuk,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Isi juga harga jual saran'),
                        value: _vm.pakaiHargaJual,
                        onChanged: _vm.setPakaiHargaJual,
                      ),
                    ]),
              ),
            const SizedBox(height: 12),
            Text(
                'Semua hitungan memakai rumus di aplikasi, bukan tebakan AI. '
                'Hasilnya perkiraan dari biaya yang kamu isi.',
                style: TextStyle(
                    color: c.textSecondary, fontSize: 11, height: 1.45)),
          ],
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (alasan != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(alasan,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.warning, fontSize: 12)),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _vm.bisaPakai
                    ? () => Navigator.pop(context, _vm.hasilPakai)
                    : null,
                child: const Text('Pakai modal ini'),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _baris(BuildContext context, int i, BarisModal b) {
    // Key tetap per baris supaya isian tidak hilang saat layar dibangun ulang.
    return Padding(
      key: ValueKey(b.id),
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 5,
          child: TextFormField(
            initialValue: b.nama,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (v) => _vm.ubahNama(b.id, v),
            decoration: dekorasi(context, 'Komponen', hint: _vm.petunjuk(i)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: TextFormField(
            initialValue: b.biaya == null ? '' : ribuan(b.biaya!),
            keyboardType: TextInputType.number,
            inputFormatters: const [RibuanFormatter()],
            onChanged: (v) =>
                _vm.ubahBiaya(b.id, v.trim().isEmpty ? null : angkaDari(v)),
            decoration: dekorasi(context, 'Biaya',
                prefix: 'Rp ',
                hint: '0',
                error: _vm.tanpaHarga(b) ? 'Isi biaya' : null),
          ),
        ),
        if (_vm.baris.length > 1)
          IconButton(
            tooltip: 'Hapus baris',
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => _vm.hapusBaris(b.id),
          ),
      ]),
    );
  }
}