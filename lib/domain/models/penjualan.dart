
/// Satu baris penjualan barang (dasar hitungan restok dan laporan).
class Penjualan {
  const Penjualan({
    required this.tgl,
    required this.produkId,
    required this.qty,
    required this.nominal,
  });

  factory Penjualan.fromJson(Map<String, dynamic> json) {
    return Penjualan(
      tgl: DateTime.parse(json['tgl'] as String),
      produkId: json['produkId'] as String,
      qty: json['qty'] as int,
      nominal: json['nominal'] as int,
    );
  }

  final DateTime tgl;
  final String produkId;
  final int qty;
  final int nominal;

  Map<String, dynamic> toJson() => {
        'tgl': tgl.toIso8601String(),
        'produkId': produkId,
        'qty': qty,
        'nominal': nominal,
      };
}
