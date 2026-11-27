
class Setoran {
  const Setoran({required this.ket, required this.nominal, required this.tgl});

  factory Setoran.fromJson(Map<String, dynamic> json) {
    return Setoran(
      ket: json['ket'] as String,
      nominal: json['nominal'] as int,
      tgl: DateTime.parse(json['tgl'] as String),
    );
  }

  final String ket;

  /// Negatif = dana dipakai.
  final int nominal;
  final DateTime tgl;

  Map<String, dynamic> toJson() =>
      {'ket': ket, 'nominal': nominal, 'tgl': tgl.toIso8601String()};
}

/// Tujuan menabung (Usaha atau Pribadi).
class Tujuan {
  const Tujuan({
    required this.id,
    required this.nama,
    required this.emoji,
    required this.jenis,
    required this.target,
    required this.mulai,
    this.tenggat,
    this.setoran = const [],
  });

  factory Tujuan.fromJson(Map<String, dynamic> json) {
    final raw = json['setoran'] as List<dynamic>? ?? const [];
    return Tujuan(
      id: json['id'] as String,
      nama: json['nama'] as String,
      emoji: json['emoji'] as String,
      jenis: json['jenis'] as String,
      target: json['target'] as int,
      mulai: DateTime.parse(json['mulai'] as String),
      tenggat: json['tenggat'] == null
          ? null
          : DateTime.parse(json['tenggat'] as String),
      setoran: raw
          .map((e) => Setoran.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String id;
  final String nama;
  final String emoji;

  /// Usaha | Pribadi
  final String jenis;
  final int target;
  final DateTime mulai;
  final DateTime? tenggat;
  final List<Setoran> setoran;

  int get terkumpul => setoran.fold<int>(0, (a, s) => a + s.nominal);

  Tujuan copyWith({
    String? nama,
    String? emoji,
    String? jenis,
    int? target,
    DateTime? tenggat,
    bool hapusTenggat = false,
    List<Setoran>? setoran,
  }) {
    return Tujuan(
      id: id,
      nama: nama ?? this.nama,
      emoji: emoji ?? this.emoji,
      jenis: jenis ?? this.jenis,
      target: target ?? this.target,
      mulai: mulai,
      tenggat: hapusTenggat ? null : (tenggat ?? this.tenggat),
      setoran: setoran ?? this.setoran,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'emoji': emoji,
        'jenis': jenis,
        'target': target,
        'mulai': mulai.toIso8601String(),
        'tenggat': tenggat?.toIso8601String(),
        'setoran': [for (final s in setoran) s.toJson()],
      };
}
