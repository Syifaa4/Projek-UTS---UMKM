/// Satu barang dalam pesan restok.
class ItemPesan {
  const ItemPesan({required this.nama, required this.qty, required this.satuan});
  final String nama;
  final int qty;
  final String satuan;
}

/// Tautan wa.me. [nomor] sudah dinormalisasi (mis. 6281234567890).
String tautanWa(String nomor, String pesan) =>
    'https://wa.me/$nomor?text=${Uri.encodeComponent(pesan)}';

/// Pesan restok ke supplier.
String pesanRestok({
  required String namaUsaha,
  required String namaSupplier,
  required List<ItemPesan> item,
}) {
  final sapa =
      namaSupplier.trim().isEmpty ? 'Halo' : 'Halo Kak ${namaSupplier.trim()}';
  final b = StringBuffer('$sapa, saya dari $namaUsaha. Saya mau pesan:\n');
  for (final i in item) {
    b.writeln('- ${i.nama} ${i.qty} ${i.satuan}');
  }
  b.write('Mohon info total harga dan estimasi pengiriman ya. Terima kasih 🙏');
  return b.toString();
}

/// Sapaan awal untuk chat ke supplier (bukan pesanan).
String pesanSapaSupplier({
  required String namaUsaha,
  required String namaSupplier,
}) {
  final sapa =
      namaSupplier.trim().isEmpty ? 'Halo' : 'Halo Kak ${namaSupplier.trim()}';
  final dari =
      namaUsaha.trim().isEmpty ? '' : ', saya dari ${namaUsaha.trim()}';
  return '$sapa$dari.';
}