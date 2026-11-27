import 'restock_calculator.dart';

enum TingkatStok { kritis, waspada, aman, belumAda }

/// Menilai seberapa gawat stok dari hasil hitungan kalkulator restok.
TingkatStok tingkatStok(RestockResult r) {
  final sisa = r.sisaHariStok;
  if (sisa == null) return TingkatStok.belumAda;
  final titik = r.titikPesanUlang;
  if (sisa <= titik) return TingkatStok.kritis;
  if (sisa <= titik * 1.6) return TingkatStok.waspada;
  return TingkatStok.aman;
}
