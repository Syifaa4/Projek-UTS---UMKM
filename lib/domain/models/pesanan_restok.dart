
/// DATA AKSI: pesanan barang ke supplier yang harus dicek kedatangannya.
/// Dicentang = barang sudah diterima (pindah ke bagian Selesai).
class PesananRestok {
  const PesananRestok({
    required this.id,
    required this.produkId,
    required this.namaProduk,
    this.emoji = '', // DIUBAH: sebelumnya required
    required this.supplier,
    required this.satuan,
    required this.qty,
    required this.hargaSatuan,
    required this.tanggal,
    this.trxId = '',
    this.selesai = false,
    this.waDibuka = false,
  });

  factory PesananRestok.fromJson(Map<String, dynamic> json) {
    return PesananRestok(
      id: json['id'] as String,
      produkId: json['produkId'] as String,
      namaProduk: json['namaProduk'] as String,
      emoji: json['emoji'] as String? ?? '', // DIUBAH: sebelumnya as String
      supplier: json['supplier'] as String,
      satuan: json['satuan'] as String,
      qty: json['qty'] as int,
      hargaSatuan: json['hargaSatuan'] as int,
      tanggal: DateTime.parse(json['tanggal'] as String),
      trxId: json['trxId'] as String? ?? '',
      selesai: json['selesai'] as bool? ?? false,
      waDibuka: json['waDibuka'] as bool? ?? false,
    );
  }

  final String id;
  final String produkId;
  final String namaProduk;
  final String emoji;
  final String supplier;
  final String satuan;
  final int qty;
  final int hargaSatuan;
  final DateTime tanggal;

  /// Transaksi "direncanakan" yang jadi nyata saat barang tiba.
  final String trxId;
  final bool selesai;

  /// WhatsApp ke supplier sudah dibuka untuk pesanan ini.
  final bool waDibuka;

  int get total => qty * hargaSatuan;

  PesananRestok copyWith({bool? selesai, bool? waDibuka}) {
    return PesananRestok(
      id: id,
      produkId: produkId,
      namaProduk: namaProduk,
      emoji: emoji,
      supplier: supplier,
      satuan: satuan,
      qty: qty,
      hargaSatuan: hargaSatuan,
      tanggal: tanggal,
      trxId: trxId,
      selesai: selesai ?? this.selesai,
      waDibuka: waDibuka ?? this.waDibuka,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'produkId': produkId,
        'namaProduk': namaProduk,
        'emoji': emoji,
        'supplier': supplier,
        'satuan': satuan,
        'qty': qty,
        'hargaSatuan': hargaSatuan,
        'tanggal': tanggal.toIso8601String(),
        'trxId': trxId,
        'selesai': selesai,
        'waDibuka': waDibuka,
      };
}