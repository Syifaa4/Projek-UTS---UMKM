import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/riwayat_repository.dart';
import '../../data/repositories/tabungan_repository.dart';
import '../../domain/format_tanggal.dart';
import '../../domain/models/tujuan.dart';
import '../../domain/saran_tabungan.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/ribuan_formatter.dart';
import 'tujuan_form_screen.dart';

/// Detail satu pos: progres, setor, pakai dana, dan riwayat.
class TujuanDetailScreen extends StatelessWidget {
  const TujuanDetailScreen({super.key, required this.id});

  final String id;

  Future<void> _ubah(BuildContext context, Tujuan t) async {
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(builder: (_) => TujuanFormScreen(awal: t)),
    );
    if (hasil == 'hapus' && context.mounted) Navigator.pop(context);
  }

  void _snack(BuildContext context, String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _setor(BuildContext context, Tujuan t) async {
    final tabungan = context.read<TabunganRepository>();
    final keuangan = context.read<KeuanganRepository>();
    final riwayat = context.read<RiwayatRepository>();
    final hasil = await showModalBottomSheet<_HasilDana>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SheetDana(
        judul: 'Setor ke ${t.nama}',
        tombol: 'Simpan setoran',
        batas: keuangan.bisaDialokasikan,
        pesanBatas: (b) =>
            'Melebihi dana yang bisa dialokasikan (${rp(b)}). Catat penjualan atau kurangi nominal.',
        saran: const [50000, 100000, 500000],
        pakai: false,
      ),
    );
    if (hasil == null) return;
    tabungan.tambahSetoran(
      t.id,
      Setoran(
          ket: hasil.ket.isEmpty ? 'Setoran' : hasil.ket,
          nominal: hasil.nominal,
          tgl: DateTime.now()),
    );
    riwayat.catat('Tabungan', 'Setor ${rp(hasil.nominal)} ke ${t.nama}');
    if (context.mounted) {
      _snack(context, 'Tersimpan: ${rp(hasil.nominal)} dialokasikan ke ${t.nama}.');
    }
  }

  Future<void> _pakai(BuildContext context, Tujuan t) async {
    final tabungan = context.read<TabunganRepository>();
    final keuangan = context.read<KeuanganRepository>();
    final riwayat = context.read<RiwayatRepository>();
    final hasil = await showModalBottomSheet<_HasilDana>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SheetDana(
        judul: 'Pakai dana ${t.nama}',
        tombol: 'Pakai dana',
        batas: t.terkumpul,
        pesanBatas: (b) => 'Dana di pos ini hanya ${rp(b)}.',
        saran: const [],
        pakai: true,
        semua: t.terkumpul,
      ),
    );
    if (hasil == null) return;
    final ket = hasil.ket.isEmpty ? 'Dana dipakai' : hasil.ket;
    tabungan.tambahSetoran(
      t.id,
      Setoran(ket: ket, nominal: -hasil.nominal, tgl: DateTime.now()),
    );
    if (hasil.catatKeluar) {
      keuangan.catatPengeluaran(hasil.nominal, 'Dana ${t.nama}', ket);
    }
    riwayat.catat(
        'Tabungan',
        'Pakai ${rp(hasil.nominal)} dari ${t.nama}'
            '${hasil.catatKeluar ? ', dicatat sebagai pengeluaran' : ''}');
    if (context.mounted) {
      _snack(
          context,
          hasil.catatKeluar
              ? 'Dana dipakai dan dicatat sebagai pengeluaran.'
              : 'Dana dipakai.');
    }
  }

  Future<void> _hapusSetoran(
      BuildContext context, Tujuan t, Setoran s) async {
    if (s.nominal < 0) {
      _snack(context,
          'Pemakaian dana tidak bisa dihapus karena sudah memengaruhi kas.');
      return;
    }
    if (t.terkumpul - s.nominal < 0) {
      _snack(context, 'Setoran ini sudah terpakai, jadi tidak bisa dihapus.');
      return;
    }
    final repo = context.read<TabunganRepository>();
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus setoran ini?'),
        content: Text('Setoran ${rp(s.nominal)} akan dihapus dari catatan.'),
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
    if (yakin == true) repo.hapusSetoran(t.id, s);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final t = context.watch<TabunganRepository>().cari(id);
    if (t == null) return const Scaffold(body: SizedBox.shrink());

    final tercapai = t.target > 0 && t.terkumpul >= t.target;
    final nilai =
        t.target == 0 ? 0.0 : (t.terkumpul / t.target).clamp(0.0, 1.0).toDouble();
    final kurang = t.target - t.terkumpul;
    final sisa = sisaHariTenggat(t);
    final saran = saranSisih(t);
    final riwayat = [...t.setoran]..sort((a, b) => b.tgl.compareTo(a.tgl));

    return Scaffold(
      appBar: AppBar(
        title: Text(t.nama),
        actions: [
          IconButton(
            tooltip: 'Ubah pos',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _ubah(context, t),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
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
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(t.emoji, style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Pos ${t.jenis}',
                      style: const TextStyle(
                          color: Colors.white70, fontWeight: FontWeight.w700)),
                ),
                if (tercapai)
                  const Icon(Icons.check_circle, color: Colors.white),
              ]),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(rp(t.terkumpul),
                    style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
              ),
              Text('dari target ${rp(t.target)}',
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: nilai,
                  minHeight: 10,
                  backgroundColor: Colors.white24,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                  tercapai
                      ? 'Target tercapai 🎉'
                      : '${(nilai * 100).round()}% · kurang ${rp(kurang)}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              if (sisa != null && !tercapai)
                Text(
                    sisa < 0
                        ? 'Tenggat ${tanggalLengkap(t.tenggat!)} sudah lewat'
                        : 'Tenggat ${tanggalLengkap(t.tenggat!)} · sisa $sisa hari',
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              if (saran != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                        'Sisihkan ±${rp(saran.nominal)} per ${saran.perMinggu ? 'minggu' : 'hari'} agar tepat waktu',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _setor(context, t),
                icon: const Icon(Icons.add),
                label: const Text('Setor'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16))),
                onPressed: t.terkumpul > 0 ? () => _pakai(context, t) : null,
                icon: const Icon(Icons.north_east),
                label: const Text('Pakai dana'),
              ),
            ),
          ]),
          const SizedBox(height: 20),
          SectionTitle('Riwayat', ikon: Icons.history),
          const SizedBox(height: 8),
          if (riwayat.isEmpty)
            Text('Belum ada setoran. Ketuk Setor untuk mulai menabung.',
                style: TextStyle(color: c.textSecondary))
          else
            for (final s in riwayat)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                  radius: 18,
                  child: Row(children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: (s.nominal >= 0 ? c.masuk : c.keluar)
                          .withValues(alpha: 0.14),
                      child: Icon(
                          s.nominal >= 0 ? Icons.south_west : Icons.north_east,
                          size: 18,
                          color: s.nominal >= 0 ? c.masuk : c.keluar),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.ket,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                '${tanggalLengkap(s.tgl)} · ${jamMenit(s.tgl)}',
                                style: TextStyle(
                                    color: c.textSecondary, fontSize: 12)),
                          ]),
                    ),
                    Text('${s.nominal >= 0 ? '+' : '-'}${rp(s.nominal.abs())}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: s.nominal >= 0 ? c.masuk : c.keluar)),
                    IconButton(
                      tooltip: 'Hapus',
                      icon: Icon(Icons.delete_outline,
                          size: 20, color: c.textSecondary),
                      onPressed: () => _hapusSetoran(context, t, s),
                    ),
                  ]),
                ),
              ),
        ],
      ),
    );
  }
}

class _HasilDana {
  const _HasilDana(this.nominal, this.ket, this.catatKeluar);
  final int nominal;
  final String ket;
  final bool catatKeluar;
}

/// Lembar bawah untuk setor / pakai dana.
class _SheetDana extends StatefulWidget {
  const _SheetDana({
    required this.judul,
    required this.tombol,
    required this.batas,
    required this.pesanBatas,
    required this.saran,
    required this.pakai,
    this.semua,
  });

  final String judul, tombol;
  final int batas;
  final String Function(int batas) pesanBatas;
  final List<int> saran;
  final bool pakai;
  final int? semua;

  @override
  State<_SheetDana> createState() => _SheetDanaState();
}

class _SheetDanaState extends State<_SheetDana> {
  final _nominal = TextEditingController();
  final _ket = TextEditingController();
  bool _catatKeluar = true;
  String? _err;

  @override
  void dispose() {
    _nominal.dispose();
    _ket.dispose();
    super.dispose();
  }

  void _simpan() {
    final n = angkaDari(_nominal.text);
    setState(() {
      if (n <= 0) {
        _err = 'Isi nominal';
      } else if (n > widget.batas) {
        _err = widget.pesanBatas(widget.batas);
      } else {
        _err = null;
      }
    });
    if (_err != null) return;
    Navigator.pop(context, _HasilDana(n, _ket.text.trim(), _catatKeluar));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.judul,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                controller: _nominal,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: const [RibuanFormatter()],
                onChanged: (_) => setState(() => _err = null),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                decoration: dekorasi(context, 'Nominal',
                    prefix: 'Rp ', hint: '0', error: _err),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final n in widget.saran)
                  ActionChip(
                    label: Text(rp(n)),
                    onPressed: () => setState(() {
                      _nominal.text = ribuan(n);
                      _err = null;
                    }),
                  ),
                if (widget.semua != null)
                  ActionChip(
                    label: const Text('Semua dana'),
                    onPressed: () => setState(() {
                      _nominal.text = ribuan(widget.semua!);
                      _err = null;
                    }),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: _ket,
                decoration: dekorasi(context, 'Catatan (opsional)',
                    hint: widget.pakai
                        ? 'mis. bayar listrik bulan ini'
                        : 'mis. sisihan hari ini'),
              ),
              if (widget.pakai) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _catatKeluar,
                  onChanged: (v) => setState(() => _catatKeluar = v),
                  title: const Text('Catat sebagai pengeluaran'),
                  subtitle: Text(
                      'Saldo kas berkurang sebesar nominal ini.',
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(onPressed: _simpan, child: Text(widget.tombol)),
            ]),
      ),
    );
  }
}
