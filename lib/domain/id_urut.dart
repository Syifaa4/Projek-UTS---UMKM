/// Angka terbesar di akhir ID ("o105" -> 105). Dipakai agar ID baru tidak
/// bentrok dengan ID yang sudah tersimpan.
int urutanTerbesar(Iterable<String> daftarId, {int minimal = 100}) {
  var maks = minimal;
  for (final id in daftarId) {
    final m = RegExp(r'(\d+)$').firstMatch(id);
    final n = m == null ? null : int.tryParse(m.group(1)!);
    if (n != null && n > maks) maks = n;
  }
  return maks;
}