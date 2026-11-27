import 'package:flutter/material.dart';

import 'common.dart';

/// Dialog meminta PIN 4 angka. Mengembalikan PIN yang diketik, atau null.
Future<String?> tampilkanDialogPin(BuildContext context,
    {String judul = 'Masukkan PIN pemilik'}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PinDialog(judul: judul),
  );
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.judul});
  final String judul;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.judul),
      content: TextField(
        controller: _pin,
        autofocus: true,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 4,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, letterSpacing: 12),
        decoration: dekorasi(context, 'PIN'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: () => Navigator.pop(context, _pin.text),
          child: const Text('Masuk'),
        ),
      ],
    );
  }
}
