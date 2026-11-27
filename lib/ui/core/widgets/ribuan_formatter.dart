import 'package:flutter/services.dart';

/// Mengetik 1500000 tampil sebagai 1.500.000 (hanya angka, maks 12 digit).
class RibuanFormatter extends TextInputFormatter {
  const RibuanFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue lama, TextEditingValue baru) {
    var digit = baru.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digit.isEmpty) return const TextEditingValue(text: '');
    if (digit.length > 12) digit = digit.substring(0, 12);
    final b = StringBuffer();
    for (var i = 0; i < digit.length; i++) {
      if (i > 0 && (digit.length - i) % 3 == 0) b.write('.');
      b.write(digit[i]);
    }
    final teks = b.toString();
    return TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
  }
}

/// "1.500.000" -> 1500000 (kosong/tidak valid -> 0).
int angkaDari(String teks) =>
    int.tryParse(teks.replaceAll('.', '').trim()) ?? 0;

/// 1500000 -> "1.500.000" (tanpa "Rp").
String ribuan(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}
