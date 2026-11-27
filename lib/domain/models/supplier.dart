
class Supplier {
  const Supplier({required this.id, required this.nama, this.wa = ''});

  factory Supplier.fromJson(Map<String, dynamic> json) {
    return Supplier(
      id: json['id'] as String,
      nama: json['nama'] as String,
      wa: json['wa'] as String? ?? '',
    );
  }

  final String id;
  final String nama;

  /// Nomor WhatsApp format internasional tanpa +, mis. 6281234567890.
  final String wa;

  Supplier copyWith({String? nama, String? wa}) =>
      Supplier(id: id, nama: nama ?? this.nama, wa: wa ?? this.wa);

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'wa': wa,
      };
}
