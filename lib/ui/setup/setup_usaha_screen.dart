import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/profil_repository.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';
import '../core/widgets/ribuan_formatter.dart';

/// Setup awal 3 langkah: data usaha -> uang kas awal -> PIN pemilik.
/// Semua diisi sendiri oleh pengguna; tidak ada angka bawaan.
class SetupUsahaScreen extends StatefulWidget {
  const SetupUsahaScreen({super.key});

  @override
  State<SetupUsahaScreen> createState() => _SetupUsahaScreenState();
}

class _SetupUsahaScreenState extends State<SetupUsahaScreen> {
  static const _jumlahLangkah = 3;
  static const _saranJenis = [
    'Makanan & minuman',
    'Fashion & pakaian',
    'Kerajinan',
    'Warung / toko kelontong',
    'Kecantikan',
    'Jasa',
    'Online shop',
  ];

  int _langkah = 0;
  bool _menyimpan = false;

  final _usaha = TextEditingController();
  final _pemilik = TextEditingController();
  final _jenis = TextEditingController();
  final _saldo = TextEditingController();
  final _batas = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();

  String? _errUsaha, _errPemilik, _errJenis, _errBatas, _errPin, _errPin2;

  @override
  void dispose() {
    for (final k in [_usaha, _pemilik, _jenis, _saldo, _batas, _pin, _pin2]) {
      k.dispose();
    }
    super.dispose();
  }

  bool _cekLangkah() {
    switch (_langkah) {
      case 0:
        setState(() {
          _errUsaha = _usaha.text.trim().isEmpty ? 'Nama usaha wajib diisi' : null;
          _errPemilik =
              _pemilik.text.trim().isEmpty ? 'Nama kamu wajib diisi' : null;
          _errJenis =
              _jenis.text.trim().isEmpty ? 'Pilih atau ketik jenis usaha' : null;
        });
        return _errUsaha == null && _errPemilik == null && _errJenis == null;
      case 1:
        final s = angkaDari(_saldo.text);
        final b = angkaDari(_batas.text);
        setState(() {
          _errBatas = b > s
              ? 'Batas aman tidak boleh lebih besar dari uang kas'
              : null;
        });
        return _errBatas == null;
      default:
        final ok = ProfilRepository.pinSah(_pin.text);
        final sama = _pin.text == _pin2.text;
        setState(() {
          _errPin = ok ? null : 'PIN harus 4 angka';
          _errPin2 = (ok && !sama) ? 'PIN tidak sama' : null;
        });
        return ok && sama;
    }
  }

  Future<void> _lanjut() async {
    if (_menyimpan || !_cekLangkah()) return;
    FocusScope.of(context).unfocus();
    if (_langkah < _jumlahLangkah - 1) {
      setState(() => _langkah++);
      return;
    }
    final repo = context.read<ProfilRepository>();
    setState(() => _menyimpan = true);
    final ok = await repo.selesaiSetup(
      namaUsaha: _usaha.text,
      jenisUsaha: _jenis.text,
      namaPemilik: _pemilik.text,
      saldoAwal: angkaDari(_saldo.text),
      batasAman: angkaDari(_batas.text),
      pin: _pin.text,
    );
    if (!ok && mounted) {
      setState(() {
        _menyimpan = false;
        _errPin = 'PIN tidak valid';
      });
    }
    // Jika berhasil, AlurAwal otomatis pindah ke aplikasi utama.
  }

  void _kembali() {
    if (_langkah > 0) setState(() => _langkah--);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return PopScope(
      canPop: _langkah == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _kembali();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(children: [
                SizedBox(
                  width: 48,
                  child: _langkah > 0
                      ? IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: _kembali)
                      : null,
                ),
                Expanded(
                  child: Text('Langkah ${_langkah + 1} dari $_jumlahLangkah',
                      style: TextStyle(
                          color: c.textSecondary, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Row(children: [
                for (var i = 0; i < _jumlahLangkah; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= _langkah ? c.accent : c.cardBorder,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: switch (_langkah) {
                  0 => _langkahUsaha(context),
                  1 => _langkahKas(context),
                  _ => _langkahPin(context),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: FilledButton(
                onPressed: _menyimpan ? null : _lanjut,
                child: _menyimpan
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(_langkah == _jumlahLangkah - 1
                        ? 'Selesai & mulai'
                        : 'Lanjut'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _judul(String judul, String isi) {
    final c = context.dg;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(judul,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      Text(isi, style: TextStyle(color: c.textSecondary, height: 1.45)),
      const SizedBox(height: 22),
    ]);
  }

  Widget _catatan(String teks) {
    final c = context.dg;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.chip,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 18, color: c.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(teks,
              style:
                  TextStyle(color: c.textSecondary, fontSize: 12, height: 1.4)),
        ),
      ]),
    );
  }

  Widget _langkahUsaha(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judul('Ceritakan usahamu',
          'Data ini dipakai untuk menyapa dan menyesuaikan aplikasi.'),
      TextField(
        controller: _usaha,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: dekorasi(context, 'Nama usaha',
            hint: 'mis. Kopi Senja', error: _errUsaha),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _pemilik,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: dekorasi(context, 'Nama kamu', error: _errPemilik),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _jenis,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        decoration: dekorasi(context, 'Jenis usaha',
            hint: 'Pilih di bawah atau ketik sendiri', error: _errJenis),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final j in _saranJenis)
          ActionChip(
            label: Text(j),
            onPressed: () => setState(() {
              _jenis.text = j;
              _errJenis = null;
            }),
          ),
      ]),
    ]);
  }

  Widget _langkahKas(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judul('Uang kas usahamu',
          'Berapa uang usaha yang kamu pegang sekarang? Boleh dikosongkan kalau mulai dari nol.'),
      TextField(
        controller: _saldo,
        keyboardType: TextInputType.number,
        inputFormatters: const [RibuanFormatter()],
        onChanged: (_) => setState(() => _errBatas = null),
        decoration: dekorasi(context, 'Uang kas saat ini',
            prefix: 'Rp ', hint: '0'),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _batas,
        keyboardType: TextInputType.number,
        inputFormatters: const [RibuanFormatter()],
        decoration: dekorasi(context, 'Batas aman kas (opsional)',
                prefix: 'Rp ', hint: '0', error: _errBatas)
            .copyWith(
          helperText:
              'Uang yang tidak boleh dipakai belanja, untuk jaga-jaga.',
          helperMaxLines: 2,
        ),
      ),
      const SizedBox(height: 18),
      _catatan(
          'Ini hanya catatan awal. Tidak ada uang yang masuk ke aplikasi, dan angkanya bisa kamu ubah nanti.'),
    ]);
  }

  Widget _langkahPin(BuildContext context) {
    InputDecoration pinDeko(String label, String? err) =>
        dekorasi(context, label, error: err).copyWith(counterText: '');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judul('Buat PIN pemilik',
          'PIN 4 angka melindungi saldo dan keputusan restok dari staf. Ingat baik-baik ya.'),
      TextField(
        controller: _pin,
        obscureText: true,
        maxLength: 4,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, letterSpacing: 12),
        decoration: pinDeko('PIN (4 angka)', _errPin),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _pin2,
        obscureText: true,
        maxLength: 4,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, letterSpacing: 12),
        decoration: pinDeko('Ulangi PIN', _errPin2),
        onSubmitted: (_) => _lanjut(),
      ),
      const SizedBox(height: 18),
      _catatan(
          'Setelah ini, saat aplikasi dibuka ulang kamu masuk sebagai staf. Ketuk lencana peran di Beranda lalu isi PIN untuk melihat saldo.'),
    ]);
  }
}
