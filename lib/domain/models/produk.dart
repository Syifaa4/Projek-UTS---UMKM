/// DATA UTAMA: barang dagangan, dikelompokkan per kategori.
/// Semua field `final` (immutable). Untuk mengubah data, pakai [copyWith].
class Produk {
  const Produk({
    required this.id,
    required this.nama,
    required this.kategori,
    this.emoji = '', // DIUBAH (a): sebelumnya required
    required this.satuan,
    required this.supplierId,
    required this.hargaBeli,
    required this.hargaJual,
    required this.stok,
    required this.rataJualHarian,
    required this.leadTime,
    required this.kelipatan,
    this.hariCadangan = 3,
    this.aktif = true,
    this.foto = const [], // BARU (a)
  });

  factory Produk.fromJson(Map<String, dynamic> json) {
    return Produk(
      id: json['id'] as String,
      nama: json['nama'] as String,
      kategori: json['kategori'] as String,
      emoji: json['emoji'] as String? ?? '', // DIUBAH (b): sebelumnya '📦'
      satuan: json['satuan'] as String,
      supplierId: json['supplierId'] as String? ?? '',
      hargaBeli: json['hargaBeli'] as int,
      hargaJual: json['hargaJual'] as int,
      stok: json['stok'] as int,
      rataJualHarian: (json['rataJualHarian'] as num? ?? 0).toDouble(),
      leadTime: json['leadTime'] as int? ?? 2,
      kelipatan: json['kelipatan'] as int? ?? 1,
      hariCadangan: json['hariCadangan'] as int? ?? 3,
      aktif: json['aktif'] as bool? ?? true,
      // BARU (b)
      foto: [
        for (final f in (json['foto'] as List<dynamic>? ?? const [])) f as String,
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'kategori': kategori,
        'emoji': emoji,
        'satuan': satuan,
        'supplierId': supplierId,
        'hargaBeli': hargaBeli,
        'hargaJual': hargaJual,
        'stok': stok,
        'rataJualHarian': rataJualHarian,
        'leadTime': leadTime,
        'kelipatan': kelipatan,
        'hariCadangan': hariCadangan,
        'aktif': aktif,
        'foto': foto, // BARU (c)
      };

  final String id;
  final String nama;
  final String kategori;
  final String emoji;

  // BARU (d)
  /// 0 sampai [maksFoto] ID foto. Yang pertama = foto utama.
  final List<String> foto;

  static const int maksFoto = 3;

  String? get fotoUtama => foto.isEmpty ? null : foto.first;

  final String satuan;

  /// Mengacu ke Supplier.id (nama & nomor WA diambil dari sana).
  final String supplierId;
  final int hargaBeli;
  final int hargaJual;
  final int stok;

  /// Rata-rata terjual per hari (dasar hitungan sisa stok).
  final double rataJualHarian;

  /// Lama barang dari supplier sampai tiba (hari).
  final int leadTime;

  /// Pesan harus kelipatan angka ini.
  final int kelipatan;

  /// Hari cadangan di atas lead time.
  final int hariCadangan;

  /// false = produk diarsipkan (tidak muncul di kasir & robot).
  final bool aktif;

  /// Stok cukup untuk berapa hari lagi. Null jika belum pernah terjual.
  double? get sisaHari => rataJualHarian <= 0 ? null : stok / rataJualHarian;

  bool get menipis {
    final s = sisaHari;
    return s != null && s <= leadTime + hariCadangan;
  }

  Produk copyWith({
    String? nama,
    String? kategori,
    String? emoji,
    String? satuan,
    String? supplierId,
    int? hargaBeli,
    int? hargaJual,
    int? stok,
    double? rataJualHarian,
    int? leadTime,
    int? kelipatan,
    int? hariCadangan,
    bool? aktif,
    List<String>? foto, // BARU (e)
  }) {
    return Produk(
      id: id,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      emoji: emoji ?? this.emoji,
      satuan: satuan ?? this.satuan,
      supplierId: supplierId ?? this.supplierId,
      hargaBeli: hargaBeli ?? this.hargaBeli,
      hargaJual: hargaJual ?? this.hargaJual,
      stok: stok ?? this.stok,
      rataJualHarian: rataJualHarian ?? this.rataJualHarian,
      leadTime: leadTime ?? this.leadTime,
      kelipatan: kelipatan ?? this.kelipatan,
      hariCadangan: hariCadangan ?? this.hariCadangan,
      aktif: aktif ?? this.aktif,
      foto: foto ?? this.foto, // BARU (e)
    );
  }
}