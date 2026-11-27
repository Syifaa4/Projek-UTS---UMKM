import 'dart:async'; // BARU (a)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart'; // BARU (a)
import 'package:provider/provider.dart';

import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../domain/hitung_modal.dart'; // BARU (Langkah 10a)
import '../../domain/models/produk.dart';
import '../../domain/models/supplier.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/ribuan_formatter.dart';
import '../hitung_modal/hitung_modal_screen.dart'; // BARU (Langkah 10a)
import '../restok/form_supplier_sheet.dart';

// DIHAPUS (b): const _emojiPilihan = [ ... ];

const _saranKategori = [
  'Makanan', 'Minuman', 'Pakaian', 'Kerajinan', 'Kecantikan', 'Lainnya',
];

const _saranSatuan = [
  'pcs', 'porsi', 'bungkus', 'kg', 'liter', 'lusin', 'pasang', 'meter',
];

/// Form tambah / ubah produk. [awal] null = produk baru.
class ProdukFormScreen extends StatefulWidget {
  const ProdukFormScreen({super.key, this.awal});

  final Produk? awal;

  @override
  State<ProdukFormScreen> createState() => _ProdukFormScreenState();
}

class _ProdukFormScreenState extends State<ProdukFormScreen> {
  late final TextEditingController _nama,
      _kategori,
      _satuan,
      _beli,
      _jual,
      _stok,
      _lead,
      _kelipatan,
      _cadangan;
  // DIHAPUS (c): late String _emoji;
  // BARU (c)
  late List<String> _foto; // ID foto yang akan disimpan, urutan = urutan tampil
  final Map<String, Uint8List> _bytes = {}; // isi foto untuk ditampilkan
  final Set<String> _baru = {}; // foto yang baru dipilih, belum tersimpan
  final _picker = ImagePicker();
  late String _supplierId;
  String? _errNama, _errKategori, _errSatuan, _errBeli, _errJual;

  bool get _edit => widget.awal != null;

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    _nama = TextEditingController(text: a?.nama ?? '');
    _kategori = TextEditingController(text: a?.kategori ?? '');
    _satuan = TextEditingController(text: a?.satuan ?? '');
    _beli = TextEditingController(text: a == null ? '' : ribuan(a.hargaBeli));
    _jual = TextEditingController(text: a == null ? '' : ribuan(a.hargaJual));
    _stok = TextEditingController(text: a == null ? '' : ribuan(a.stok));
    _lead = TextEditingController(text: '${a?.leadTime ?? 2}');
    _kelipatan = TextEditingController(text: '${a?.kelipatan ?? 1}');
    _cadangan = TextEditingController(text: '${a?.hariCadangan ?? 3}');
    // DIUBAH (d): sebelumnya _emoji = a?.emoji ?? '📦';
    _foto = [...?a?.foto];
    final repo = context.read<ProdukRepository>();
    for (final id in _foto) {
      repo.ambilFoto(id).then((b) {
        if (b != null && mounted) setState(() => _bytes[id] = b);
      });
    }
    _supplierId = a?.supplierId ?? '';
  }

  @override
  void dispose() {
    for (final k in [
      _nama, _kategori, _satuan, _beli, _jual, _stok, _lead, _kelipatan,
      _cadangan,
    ]) {
      k.dispose();
    }
    super.dispose();
  }

  int _angka(TextEditingController k, int bawaan) =>
      k.text.trim().isEmpty ? bawaan : angkaDari(k.text);

  // BARU (Langkah 10b) ------------------------------------------ hitung modal

  /// Buka layar Hitung modal, lalu isi kolom modal (dan harga jual).
  Future<void> _hitungModal() async {
    final hasil = await Navigator.push<PakaiModal>(
      context,
      MaterialPageRoute(
        builder: (_) => HitungModalScreen(
          namaProduk: _nama.text.trim(),
          satuan: _satuan.text.trim(),
        ),
      ),
    );
    if (hasil == null || !mounted) return;
    setState(() {
      _beli.text = ribuan(hasil.modal);
      _errBeli = null;
      final jual = hasil.hargaJual;
      if (jual != null) {
        _jual.text = ribuan(jual);
        _errJual = null;
      }
    });
  }
  // ---------------------------------------------------------------------

  void _simpan() {
    final repo = context.read<ProdukRepository>();
    final nama = _nama.text.trim();
    final kategori = _kategori.text.trim();
    final satuan = _satuan.text.trim();
    final beli = angkaDari(_beli.text);
    final jual = angkaDari(_jual.text);

    setState(() {
      _errNama = nama.isEmpty
          ? 'Nama produk wajib diisi'
          : (repo.namaSudahAda(nama, kecuali: widget.awal?.id)
              ? 'Sudah ada produk dengan nama ini'
              : null);
      _errKategori = kategori.isEmpty ? 'Isi atau pilih kategori' : null;
      _errSatuan = satuan.isEmpty ? 'Isi atau pilih satuan' : null;
      _errJual = jual <= 0 ? 'Harga jual wajib diisi' : null;
      _errBeli = null;
    });
    if (_errNama != null ||
        _errKategori != null ||
        _errSatuan != null ||
        _errJual != null) {
      return;
    }

    final kelipatan = _angka(_kelipatan, 1);
    final produk = Produk(
      id: widget.awal?.id ?? repo.idBaru(),
      nama: nama,
      kategori: kategori,
      foto: _foto, // DIUBAH (f): sebelumnya emoji: _emoji,
      satuan: satuan,
      supplierId: _supplierId,
      hargaBeli: beli,
      hargaJual: jual,
      stok: _angka(_stok, 0),
      rataJualHarian: widget.awal?.rataJualHarian ?? 0,
      leadTime: _angka(_lead, 2),
      kelipatan: kelipatan < 1 ? 1 : kelipatan,
      hariCadangan: _angka(_cadangan, 3),
      aktif: true,
    );

    final pesan = ScaffoldMessenger.of(context);
    if (_edit) {
      repo.perbarui(produk);
    } else {
      repo.tambah(produk);
    }
    // BARU (f): simpan foto baru, buang foto lama yang dihapus pengguna.
    for (final id in _baru) {
      final b = _bytes[id];
      if (b != null && _foto.contains(id)) unawaited(repo.simpanFoto(id, b));
    }
    for (final lama in widget.awal?.foto ?? const <String>[]) {
      if (!_foto.contains(lama)) unawaited(repo.hapusFoto(lama));
    }
    Navigator.pop(context);
    pesan
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
          content: Text(_edit
              ? '${produk.nama} diperbarui.'
              : '${produk.nama} ditambahkan.')));
  }

  Future<void> _arsipkan() async {
    final a = widget.awal;
    if (a == null) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Arsipkan ${a.nama}?'),
        content: const Text(
            'Produk disembunyikan dari daftar dan robot restok. Riwayat penjualan tetap tersimpan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    final repo = context.read<ProdukRepository>();
    final pesan = ScaffoldMessenger.of(context);
    repo.arsipkan(a.id);
    Navigator.pop(context);
    pesan
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text('${a.nama} diarsipkan.')));
  }

  // BARU (e) ------------------------------------------------------- foto

  void _pesan(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _pilihSumber() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (sumber != null) await _ambilFoto(sumber);
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    if (_foto.length >= Produk.maksFoto) return;
    try {
      final x = await _picker.pickImage(
        source: sumber,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 65,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 600 * 1024) {
        _pesan('Foto terlalu besar. Pilih foto lain atau ambil ulang.');
        return;
      }
      final id = 'f${DateTime.now().microsecondsSinceEpoch}';
      setState(() {
        _bytes[id] = bytes;
        _baru.add(id);
        _foto = [..._foto, id];
      });
    } catch (_) {
      if (mounted) _pesan('Kamera atau galeri tidak bisa dibuka.');
    }
  }

  void _hapusFoto(String id) => setState(() {
        _foto = _foto.where((f) => f != id).toList();
        _bytes.remove(id);
        _baru.remove(id);
      });

  void _jadikanUtama(int i) => setState(() {
        final id = _foto[i];
        _foto = [id, ..._foto.where((f) => f != id)];
      });

  Widget _kotakFoto(int i) {
    final c = context.dg;
    final id = _foto[i];
    final bytes = _bytes[id];
    return GestureDetector(
      onTap: i == 0 ? null : () => _jadikanUtama(i),
      child: Stack(fit: StackFit.expand, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: bytes == null
              ? ColoredBox(
                  color: c.chip,
                  child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2)))
              : Image.memory(bytes, fit: BoxFit.cover),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => _hapusFoto(id),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                  color: Colors.black54, shape: BoxShape.circle),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
        if (i == 0)
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: c.accent, borderRadius: BorderRadius.circular(99)),
              child: Text('Utama',
                  style: TextStyle(
                      color: c.onAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
    );
  }

  Widget _kotakTambah(bool aktif) {
    final c = context.dg;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: aktif ? _pilihSumber : null,
      child: Container(
        decoration: BoxDecoration(
          color: c.chip,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: aktif ? c.accent : c.cardBorder, width: aktif ? 1.5 : 1),
        ),
        child: Icon(Icons.add_a_photo_outlined,
            color: aktif ? c.accent : c.textSecondary.withValues(alpha: 0.4)),
      ),
    );
  }
  // ---------------------------------------------------------------------

  // ------------------------------------------------------------ supplier

  Future<void> _pilihSupplier() async {
    final repo = context.read<SupplierRepository>();
    final hasil = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final daftar = repo.semua;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.7),
            child: ListView(shrinkWrap: true, children: [
              ListTile(
                leading: const Icon(Icons.remove_circle_outline),
                title: const Text('Belum ada / isi nanti'),
                trailing: _supplierId.isEmpty ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, ''),
              ),
              for (final s in daftar)
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: Text(s.nama),
                  subtitle: Text(s.wa.isEmpty ? 'Nomor WA belum diisi' : '+${s.wa}'),
                  trailing: s.id == _supplierId ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, s.id),
                ),
              ListTile(
                leading: Icon(Icons.add_circle_outline, color: context.dg.accent),
                title: Text('Tambah supplier baru',
                    style: TextStyle(
                        color: context.dg.accent,
                        fontWeight: FontWeight.w800)),
                onTap: () => Navigator.pop(ctx, '__baru__'),
              ),
            ]),
          ),
        );
      },
    );
    if (hasil == null || !mounted) return;
    if (hasil != '__baru__') {
      setState(() => _supplierId = hasil);
      return;
    }
    final baru = await showFormSupplier(context);
    if (baru == null || !mounted) return;
    final dengan = Supplier(id: repo.idBaru(), nama: baru.nama, wa: baru.wa);
    repo.tambah(dengan);
    setState(() => _supplierId = dengan.id);
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final produkRepo = context.watch<ProdukRepository>();
    final suppliers = context.watch<SupplierRepository>().semua;
    final namaSupplier = suppliers
            .where((s) => s.id == _supplierId)
            .map((s) => s.nama)
            .firstOrNull ??
        'Belum ada / isi nanti';

    final kategoriAda = produkRepo.kategori;
    final saranKategori = [
      ...kategoriAda,
      ..._saranKategori.where((k) => !kategoriAda.contains(k)),
    ];

    final beli = angkaDari(_beli.text);
    final jual = angkaDari(_jual.text);
    final untung = jual - beli;

    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Ubah produk' : 'Tambah produk')),
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // DIUBAH (g): kartu pilih emoji diganti kartu foto produk
              GlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Expanded(
                          child: Text('Foto produk',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800)),
                        ),
                        Text('${_foto.length}/${Produk.maksFoto}',
                            style: TextStyle(color: c.textSecondary)),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                          'Foto pertama jadi foto utama. Ketuk foto lain untuk menjadikannya utama.',
                          style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12,
                              height: 1.4)),
                      const SizedBox(height: 12),
                      Row(children: [
                        for (var i = 0; i < Produk.maksFoto; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: i < _foto.length
                                  ? _kotakFoto(i)
                                  : _kotakTambah(i == _foto.length),
                            ),
                          ),
                        ],
                      ]),
                    ]),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: dekorasi(context, 'Nama produk',
                    hint: 'mis. Kopi susu, Kaos polos, Tas rajut',
                    error: _errNama),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _kategori,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: dekorasi(context, 'Kategori',
                    hint: 'Pilih di bawah atau ketik sendiri',
                    error: _errKategori),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final k in saranKategori)
                  ActionChip(
                    label: Text(k),
                    onPressed: () => setState(() {
                      _kategori.text = k;
                      _errKategori = null;
                    }),
                  ),
              ]),
              const SizedBox(height: 14),
              TextField(
                controller: _satuan,
                textInputAction: TextInputAction.next,
                decoration: dekorasi(context, 'Satuan jual',
                    hint: 'mis. pcs, porsi, kg', error: _errSatuan),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final s in _saranSatuan)
                  ActionChip(
                    label: Text(s),
                    onPressed: () => setState(() {
                      _satuan.text = s;
                      _errSatuan = null;
                    }),
                  ),
              ]),
              const SizedBox(height: 18),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: TextField(
                    controller: _beli,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [RibuanFormatter()],
                    onChanged: (_) => setState(() {}),
                    decoration: dekorasi(context, 'Harga modal',
                        prefix: 'Rp ', hint: '0', error: _errBeli),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _jual,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [RibuanFormatter()],
                    onChanged: (_) => setState(() => _errJual = null),
                    decoration: dekorasi(context, 'Harga jual',
                        prefix: 'Rp ', hint: '0', error: _errJual),
                  ),
                ),
              ]),
              // BARU (Langkah 10c): tombol buka layar Hitung modal
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _hitungModal,
                  icon: const Icon(Icons.calculate_outlined, size: 18),
                  label: const Text('Hitung modal'),
                ),
              ),
              if (jual > 0) ...[
                const SizedBox(height: 8),
                Text(
                  untung >= 0
                      ? 'Untung per satuan ${rp(untung)}${beli > 0 ? ' (${(untung / beli * 100).round()}% dari modal)' : ''}'
                      : 'Harga jual di bawah modal: rugi ${rp(-untung)} per satuan',
                  style: TextStyle(
                      color: untung >= 0 ? c.masuk : c.keluar,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _stok,
                keyboardType: TextInputType.number,
                inputFormatters: const [RibuanFormatter()],
                decoration: dekorasi(
                        context, _edit ? 'Stok saat ini' : 'Stok awal',
                        hint: '0')
                    .copyWith(
                  helperText: _edit
                      ? 'Ubah angka ini kalau stok di rak berbeda dengan catatan.'
                      : 'Jumlah barang yang kamu punya sekarang. Boleh 0.',
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pilihSupplier,
                child: InputDecorator(
                  decoration: dekorasi(context, 'Supplier / tempat kulakan'),
                  child: Row(children: [
                    Expanded(
                        child: Text(namaSupplier,
                            overflow: TextOverflow.ellipsis)),
                    const Icon(Icons.arrow_drop_down),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Pengaturan restok (opsional)',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Sudah ada nilai bawaan yang aman',
                      style: TextStyle(color: c.textSecondary, fontSize: 12)),
                  children: [
                    const SizedBox(height: 8),
                    _angkaKecil(_lead, 'Lama barang sampai (hari)',
                        'Dari pesan sampai barang tiba.'),
                    const SizedBox(height: 12),
                    _angkaKecil(_kelipatan, 'Pesan per kelipatan',
                        'Mis. 12 kalau supplier jual per lusin.'),
                    const SizedBox(height: 12),
                    _angkaKecil(_cadangan, 'Cadangan stok (hari)',
                        'Tambahan hari supaya tidak kehabisan.'),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              if (_edit) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: c.keluar,
                    side: BorderSide(color: c.keluar.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _arsipkan,
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Arsipkan produk'),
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
              child: Text(_edit ? 'Simpan perubahan' : 'Simpan produk'),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _angkaKecil(TextEditingController k, String label, String bantu) {
    return TextField(
      controller: k,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: dekorasi(context, label)
          .copyWith(helperText: bantu, helperMaxLines: 2),
    );
  }
}