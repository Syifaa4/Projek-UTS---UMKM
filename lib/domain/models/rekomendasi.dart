enum StatusRekomendasi { menunggu, disetujui, ditolak }

/// Usulan restok dari robot. Pemilik yang memutuskan.
class Rekomendasi {
  const Rekomendasi({
    required this.id,
    required this.produkId,
    required this.qty,
    required this.harga,
    required this.sisaHari,
    required this.lonjakan,
    required this.tgl,
    this.status = StatusRekomendasi.menunggu,
    this.alasan,
    this.waktuTolak,
    this.pesananId,
  });

  final String id;
  final String produkId;
  final int qty;
  final int harga;
  final double sisaHari;
  final bool lonjakan;
  final DateTime tgl;
  final StatusRekomendasi status;
  final String? alasan;
  final DateTime? waktuTolak;

  /// Pesanan di checklist yang dibuat saat disetujui.
  final String? pesananId;

  int get total => qty * harga;

  Rekomendasi copyWith({
    int? qty,
    StatusRekomendasi? status,
    String? alasan,
    DateTime? waktuTolak,
    String? pesananId,
    bool hapusPenolakan = false,
  }) {
    return Rekomendasi(
      id: id,
      produkId: produkId,
      qty: qty ?? this.qty,
      harga: harga,
      sisaHari: sisaHari,
      lonjakan: lonjakan,
      tgl: tgl,
      status: status ?? this.status,
      alasan: hapusPenolakan ? null : (alasan ?? this.alasan),
      waktuTolak: hapusPenolakan ? null : (waktuTolak ?? this.waktuTolak),
      pesananId: pesananId ?? this.pesananId,
    );
  }
}
