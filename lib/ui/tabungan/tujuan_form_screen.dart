import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/tabungan_repository.dart';
import '../../domain/format_tanggal.dart';
import '../../domain/models/tujuan.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/ribuan_formatter.dart';

const _emojiTujuan = [
  '💰', '💡', '💧', '🏪', '🛡️', '📦', '🧾', '🛠️', '👥', '🕋',
  '🎓', '🏠', '🚗', '✈️', '💍', '🏥', '👶', '🎉', '📱', '🌱',
];

/// Contoh cepat: (emoji, nama, jenis).
const _template = [
  ('💡', 'Listrik & air', 'Usaha'),
  ('🏪', 'Sewa tempat', 'Usaha'),
  ('🛡️', 'Dana darurat', 'Usaha'),
  ('📦', 'Modal stok', 'Usaha'),
  ('👥', 'Gaji karyawan', 'Usaha'),
  ('🕋', 'Umrah / Haji', 'Pribadi'),
  ('🎓', 'Pendidikan anak', 'Pribadi'),
  ('🏠', 'Rumah', 'Pribadi'),
];

/// Form buat / ubah pos tabungan. [awal] null = pos baru.
/// Saat pos dihapus, layar ini menutup dengan hasil 'hapus'.
class TujuanFormScreen extends StatefulWidget {
  const TujuanFormScreen({super.key, this.awal});

  final Tujuan? awal;

  @override
  State<TujuanFormScreen> createState() => _TujuanFormScreenState();
}

class _TujuanFormScreenState extends State<TujuanFormScreen> {
  late final TextEditingController _nama;
  late final TextEditingController _target;
  late String _emoji;
  late String _jenis;
  DateTime? _tenggat;
  String? _errNama, _errTarget;

  bool get _edit => widget.awal != null;

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    _nama = TextEditingController(text: a?.nama ?? '');
    _target = TextEditingController(text: a == null ? '' : ribuan(a.target));
    _emoji = a?.emoji ?? '💰';
    _jenis = a?.jenis ?? 'Usaha';
    _tenggat = a?.tenggat;
  }

  @override
  void dispose() {
    _nama.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pilihTenggat() async {
    final sekarang = DateTime.now();
    final hari = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tenggat != null && !_tenggat!.isBefore(hari)
          ? _tenggat!
          : hari.add(const Duration(days: 30)),
      firstDate: hari,
      lastDate: DateTime(hari.year + 10),
      helpText: 'Pilih tenggat',
    );
    if (hasil != null && mounted) setState(() => _tenggat = hasil);
  }

  void _simpan() {
    final repo = context.read<TabunganRepository>();
    final nama = _nama.text.trim();
    final target = angkaDari(_target.text);
    setState(() {
      _errNama = nama.isEmpty ? 'Nama pos wajib diisi' : null;
      _errTarget = target <= 0 ? 'Isi target yang ingin dicapai' : null;
    });
    if (_errNama != null || _errTarget != null) return;

    final pesan = ScaffoldMessenger.of(context);
    final a = widget.awal;
    if (a != null) {
      repo.perbarui(a.copyWith(
        nama: nama,
        emoji: _emoji,
        jenis: _jenis,
        target: target,
        tenggat: _tenggat,
        hapusTenggat: _tenggat == null,
      ));
    } else {
      repo.tambah(Tujuan(
        id: repo.idBaru(),
        nama: nama,
        emoji: _emoji,
        jenis: _jenis,
        target: target,
        mulai: DateTime.now(),
        tenggat: _tenggat,
      ));
    }
    Navigator.pop(context);
    pesan
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
          content: Text(a == null ? 'Pos $nama dibuat.' : 'Pos $nama diperbarui.')));
  }

  Future<void> _hapus() async {
    final a = widget.awal;
    if (a == null) return;
    final repo = context.read<TabunganRepository>();
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus pos ${a.nama}?'),
        content: Text(a.terkumpul > 0
            ? 'Catatan dana ${rp(a.terkumpul)} di pos ini akan dilepas kembali ke kas yang tersedia. Uang aslinya tidak berubah.'
            : 'Pos ini akan dihapus.'),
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
    if (yakin != true || !mounted) return;
    repo.hapus(a.id);
    Navigator.pop(context, 'hapus');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Ubah pos' : 'Pos tabungan baru')),
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (!_edit) ...[
                Text('Mulai cepat',
                    style: TextStyle(
                        color: c.textSecondary, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final (e, n, j) in _template)
                    ActionChip(
                      avatar: Text(e),
                      label: Text(n),
                      onPressed: () => setState(() {
                        _emoji = e;
                        _nama.text = n;
                        _jenis = j;
                        _errNama = null;
                      }),
                    ),
                ]),
                const SizedBox(height: 16),
              ],
              GlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        IconTile(
                            warna: c.accent,
                            ukuran: 56,
                            child: Text(_emoji,
                                style: const TextStyle(fontSize: 30))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Pilih ikon',
                              style: TextStyle(
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final e in _emojiTujuan)
                          GestureDetector(
                            onTap: () => setState(() => _emoji = e),
                            child: Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: e == _emoji
                                    ? c.accent.withValues(alpha: 0.18)
                                    : c.chip,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: e == _emoji
                                        ? c.accent
                                        : Colors.transparent,
                                    width: 2),
                              ),
                              child:
                                  Text(e, style: const TextStyle(fontSize: 22)),
                            ),
                          ),
                      ]),
                    ]),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nama,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: dekorasi(context, 'Nama pos',
                    hint: 'mis. Bayar listrik, Umrah', error: _errNama),
              ),
              const SizedBox(height: 14),
              Text('Jenis pos',
                  style: TextStyle(
                      color: c.textSecondary, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(children: [
                for (final j in const ['Usaha', 'Pribadi']) ...[
                  Expanded(
                    child: ChoiceChip(
                      showCheckmark: false,
                      selected: _jenis == j,
                      selectedColor: c.accent,
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(j,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color:
                                    _jenis == j ? c.onAccent : c.textPrimary)),
                      ),
                      onSelected: (_) => setState(() => _jenis = j),
                    ),
                  ),
                  if (j == 'Usaha') const SizedBox(width: 8),
                ],
              ]),
              const SizedBox(height: 14),
              TextField(
                controller: _target,
                keyboardType: TextInputType.number,
                inputFormatters: const [RibuanFormatter()],
                onChanged: (_) => setState(() => _errTarget = null),
                decoration: dekorasi(context, 'Target dana',
                    prefix: 'Rp ', hint: '0', error: _errTarget),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pilihTenggat,
                child: InputDecorator(
                  decoration: dekorasi(context, 'Tenggat (opsional)'),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                          _tenggat == null
                              ? 'Tanpa tenggat'
                              : tanggalLengkap(_tenggat!),
                          style: TextStyle(
                              color: _tenggat == null
                                  ? c.textSecondary
                                  : c.textPrimary)),
                    ),
                    if (_tenggat != null)
                      GestureDetector(
                        onTap: () => setState(() => _tenggat = null),
                        child: Icon(Icons.close,
                            size: 20, color: c.textSecondary),
                      )
                    else
                      Icon(Icons.event, size: 20, color: c.textSecondary),
                  ]),
                ),
              ),
              const SizedBox(height: 6),
              Text('Dengan tenggat, aplikasi menyarankan berapa yang perlu disisihkan.',
                  style: TextStyle(color: c.textSecondary, fontSize: 12)),
              if (_edit) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: c.keluar,
                    side: BorderSide(color: c.keluar.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _hapus,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus pos'),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              onPressed: _simpan,
              child: Text(_edit ? 'Simpan perubahan' : 'Buat pos'),
            ),
          ),
        ),
      ]),
    );
  }
}
