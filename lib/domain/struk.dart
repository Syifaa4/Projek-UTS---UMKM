import 'format_rupiah.dart';
import 'format_tanggal.dart';
import 'models/transaksi.dart';

/// Judul struk menurut jenis transaksi.
String judulStruk(Transaksi t) {
  if (!t.masuk) return 'BUKTI PENGELUARAN';
  return t.kategori == 'Penjualan' ? 'STRUK PENJUALAN' : 'CATATAN UANG MASUK';
}

/// Teks struk polos, siap disalin / dibagikan.
String teksStruk(Transaksi t, String namaUsaha) {
  final b = StringBuffer()
    ..writeln(namaUsaha)
    ..writeln(judulStruk(t))
    ..writeln('${tanggalLengkap(t.tgl)} · ${jamMenit(t.tgl)}');
  if (t.id.isNotEmpty) b.writeln('No. ${t.id}');
  b.writeln('--------------------------');
  if (t.rincian.isEmpty) {
    b.writeln('${t.kategori}: ${t.ket}');
  } else {
    for (final r in t.rincian) {
      b.writeln(r.nama);
      b.writeln(
          '  ${r.qty} ${r.satuan} x ${formatRupiah(r.harga)} = ${formatRupiah(r.subtotal)}');
    }
  }
  b
    ..writeln('--------------------------')
    ..write('TOTAL ${formatRupiah(t.nominal)}');
  return b.toString();
}