import 'package:flutter/material.dart';

import '../../domain/models/supplier.dart';
import '../../domain/nomor_wa.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';

/// Lembar bawah untuk menambah / mengubah supplier.
/// Mengembalikan [Supplier] (id = awal?.id, atau kosong jika baru).
/// [wajibWa] true = nomor WhatsApp harus diisi (saat akan memesan).
Future<Supplier?> showFormSupplier(
  BuildContext context, {
  Supplier? awal,
  String? judul,
  bool wajibWa = false,
}) {
  return showModalBottomSheet<Supplier>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FormSupplierSheet(awal: awal, judul: judul, wajibWa: wajibWa),
  );
}

class FormSupplierSheet extends StatefulWidget {
  const FormSupplierSheet({
    super.key,
    this.awal,
    this.judul,
    this.wajibWa = false,
  });

  final Supplier? awal;
  final String? judul;
  final bool wajibWa;

  @override
  State<FormSupplierSheet> createState() => _FormSupplierSheetState();
}

class _FormSupplierSheetState extends State<FormSupplierSheet> {
  late final TextEditingController _nama;
  late final TextEditingController _wa;
  String? _errNama, _errWa;

  @override
  void initState() {
    super.initState();
    final a = widget.awal;
    _nama = TextEditingController(text: a?.nama ?? '');
    final wa = a?.wa ?? '';
    // Tampilkan 0812... agar akrab, bukan 62812...
    _wa = TextEditingController(
        text: wa.startsWith('62') ? '0${wa.substring(2)}' : wa);
  }

  @override
  void dispose() {
    _nama.dispose();
    _wa.dispose();
    super.dispose();
  }

  void _simpan() {
    final nama = _nama.text.trim();
    final teksWa = _wa.text.trim();
    final wa = normalisasiWa(teksWa);
    setState(() {
      _errNama = nama.isEmpty ? 'Nama supplier wajib diisi' : null;
      if (teksWa.isEmpty) {
        _errWa = widget.wajibWa
            ? 'Nomor WhatsApp wajib diisi untuk memesan'
            : null;
      } else {
        _errWa = waSah(wa) ? null : 'Nomor WhatsApp tidak valid';
      }
    });
    if (_errNama != null || _errWa != null) return;
    Navigator.pop(
      context,
      Supplier(id: widget.awal?.id ?? '', nama: nama, wa: teksWa.isEmpty ? '' : wa),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final judul =
        widget.judul ?? (widget.awal == null ? 'Supplier baru' : 'Ubah supplier');
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(judul,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                controller: _nama,
                autofocus: widget.awal == null,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: dekorasi(context, 'Nama supplier / reseller',
                    hint: 'mis. Pak Budi', error: _errNama),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _wa,
                keyboardType: TextInputType.phone,
                onSubmitted: (_) => _simpan(),
                decoration: dekorasi(
                        context,
                        widget.wajibWa
                            ? 'Nomor WhatsApp'
                            : 'Nomor WhatsApp (opsional)',
                        hint: '0812 3456 7890',
                        error: _errWa)
                    .copyWith(
                  helperText:
                      'Dipakai untuk kirim pesan restok lewat WhatsApp.',
                  helperStyle: TextStyle(color: c.textSecondary),
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                  onPressed: _simpan, child: const Text('Simpan supplier')),
            ]),
      ),
    );
  }
}
