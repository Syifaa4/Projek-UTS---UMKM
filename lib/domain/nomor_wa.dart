/// Mengubah nomor WhatsApp yang diketik pengguna ke format internasional
/// tanpa tanda plus, siap dipakai untuk tautan wa.me.
///
///   0812-3456-7890   -> 6281234567890
///   +62 812 3456 7890 -> 6281234567890
///   812 3456 7890    -> 6281234567890
String normalisasiWa(String input) {
  var d = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('0')) {
    d = '62${d.substring(1)}';
  } else if (d.startsWith('8')) {
    d = '62$d';
  }
  return d;
}

/// Nomor (hasil [normalisasiWa]) masuk akal: 10 sampai 15 angka.
bool waSah(String nomor) => RegExp(r'^[1-9]\d{9,14}$').hasMatch(nomor);
