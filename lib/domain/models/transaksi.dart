
/// Satu baris rincian di struk (nama barang, jumlah, harga saat dijual).
/// Disimpan sebagai salinan, jadi struk lama tidak berubah walau harga
/// produk diubah kemudian.
class RincianTransaksi {
  const RincianTransaksi({
    required this.nama,
    required this.qty,
    required this.harga,
    this.satuan = '',
  });

  factory RincianTransaksi.fromJson(Map<String, dynamic> json) {
    return RincianTransaksi(
      nama: json['nama'] as String,
      qty: json['qty'] as int,
      harga: json['harga'] as int,
      satuan: json['satuan'] as String? ?? '',
    );
  }

  final String nama;
  final int qty;
  final int harga;
  final String satuan;

  int get subtotal => qty * harga;

  Map<String, dynamic> toJson() =>
      {'nama': nama, 'qty': qty, 'harga': harga, 'satuan': satuan};
}

/// Satu catatan uang masuk/keluar. `direncanakan` = belum terjadi
/// (mis. pesanan yang belum tiba), belum mengurangi saldo.
class Transaksi {
  const Transaksi({
    required this.id,
    required this.tgl,
    required this.masuk,
    required this.kategori,
    required this.ket,
    required this.nominal,
    this.direncanakan = false,
    this.rincian = const [],
  });

  factory Transaksi.fromJson(Map<String, dynamic> json) {
    return Transaksi(
      id: json['id'] as String,
      tgl: DateTime.parse(json['tgl'] as String),
      masuk: json['masuk'] as bool,
      kategori: json['kategori'] as String,
      ket: json['ket'] as String,
      nominal: json['nominal'] as int,
      direncanakan: json['direncanakan'] as bool? ?? false,
      rincian: [
        for (final r in (json['rincian'] as List<dynamic>? ?? const []))
          RincianTransaksi.fromJson(r as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final DateTime tgl;
  final bool masuk;
  final String kategori;
  final String ket;
  final int nominal;
  final bool direncanakan;

  /// Rincian barang (hanya untuk penjualan). Kosong untuk jenis lain.
  final List<RincianTransaksi> rincian;

  Transaksi copyWith({int? nominal, bool? direncanakan}) {
    return Transaksi(
      id: id,
      tgl: tgl,
      masuk: masuk,
      kategori: kategori,
      ket: ket,
      nominal: nominal ?? this.nominal,
      direncanakan: direncanakan ?? this.direncanakan,
      rincian: rincian,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tgl': tgl.toIso8601String(),
        'masuk': masuk,
        'kategori': kategori,
        'ket': ket,
        'nominal': nominal,
        'direncanakan': direncanakan,
        'rincian': [for (final r in rincian) r.toJson()],
      };
}
