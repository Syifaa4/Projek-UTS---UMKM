/// Profil usaha + aturan hitung robot.
/// PIN TIDAK disimpan polos: hanya hash + garam acak.
class PengaturanUsaha {
  const PengaturanUsaha({
    this.namaUsaha = '',
    this.jenisUsaha = '',
    this.namaPemilik = '',
    this.saldoAwal = 0,
    this.pinHash = '',
    this.pinGaram = '',
    this.sudahOnboarding = false,
    this.sudahIntro = false,
    this.sudahMasuk = false,
    this.emailAkun = '',
    this.batasAman = 0,
    this.hariCakupan = 14,
    this.masaTahanTolak = 3,
    this.persenSisih = 10,
    this.ambang = 3.0,
  });

  factory PengaturanUsaha.fromJson(Map<String, dynamic> json) {
    return PengaturanUsaha(
      namaUsaha: json['namaUsaha'] as String? ?? '',
      jenisUsaha: json['jenisUsaha'] as String? ?? '',
      namaPemilik: json['namaPemilik'] as String? ?? '',
      saldoAwal: json['saldoAwal'] as int? ?? 0,
      pinHash: json['pinHash'] as String? ?? '',
      pinGaram: json['pinGaram'] as String? ?? '',
      sudahOnboarding: json['sudahOnboarding'] as bool? ?? false,
      sudahIntro: json['sudahIntro'] as bool? ?? false,
      sudahMasuk: json['sudahMasuk'] as bool? ?? false,
      emailAkun: json['emailAkun'] as String? ?? '',
      batasAman: json['batasAman'] as int? ?? 0,
      hariCakupan: json['hariCakupan'] as int? ?? 14,
      masaTahanTolak: json['masaTahanTolak'] as int? ?? 3,
      persenSisih: json['persenSisih'] as int? ?? 10,
      ambang: (json['ambang'] as num?)?.toDouble() ?? 3.0,
    );
  }

  final String namaUsaha;
  final String jenisUsaha;
  final String namaPemilik;

  /// Modal/uang kas saat mulai memakai aplikasi (diisi sekali di onboarding).
  final int saldoAwal;
  final String pinHash;
  final String pinGaram;
  /// Sudah melihat layar perkenalan.
  final bool sudahIntro;

  /// Sudah masuk (akun contoh). Keluar mengembalikan ke layar masuk.
  final bool sudahMasuk;
  final String emailAkun;

  /// Sudah mengisi data usaha + PIN (setup awal selesai).
  final bool sudahOnboarding;

  // Aturan robot
  final int batasAman;
  final int hariCakupan;
  final int masaTahanTolak;
  final int persenSisih;
  final double ambang;

  bool get punyaPin => pinHash.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'namaUsaha': namaUsaha,
        'jenisUsaha': jenisUsaha,
        'namaPemilik': namaPemilik,
        'saldoAwal': saldoAwal,
        'pinHash': pinHash,
        'pinGaram': pinGaram,
        'sudahOnboarding': sudahOnboarding,
        'sudahIntro': sudahIntro,
        'sudahMasuk': sudahMasuk,
        'emailAkun': emailAkun,
        'batasAman': batasAman,
        'hariCakupan': hariCakupan,
        'masaTahanTolak': masaTahanTolak,
        'persenSisih': persenSisih,
        'ambang': ambang,
      };

  PengaturanUsaha copyWith({
    String? namaUsaha,
    String? jenisUsaha,
    String? namaPemilik,
    int? saldoAwal,
    String? pinHash,
    String? pinGaram,
    bool? sudahOnboarding,
    bool? sudahIntro,
    bool? sudahMasuk,
    String? emailAkun,
    int? batasAman,
    int? hariCakupan,
    int? masaTahanTolak,
    int? persenSisih,
    double? ambang,
  }) {
    return PengaturanUsaha(
      namaUsaha: namaUsaha ?? this.namaUsaha,
      jenisUsaha: jenisUsaha ?? this.jenisUsaha,
      namaPemilik: namaPemilik ?? this.namaPemilik,
      saldoAwal: saldoAwal ?? this.saldoAwal,
      pinHash: pinHash ?? this.pinHash,
      pinGaram: pinGaram ?? this.pinGaram,
      sudahOnboarding: sudahOnboarding ?? this.sudahOnboarding,
      sudahIntro: sudahIntro ?? this.sudahIntro,
      sudahMasuk: sudahMasuk ?? this.sudahMasuk,
      emailAkun: emailAkun ?? this.emailAkun,
      batasAman: batasAman ?? this.batasAman,
      hariCakupan: hariCakupan ?? this.hariCakupan,
      masaTahanTolak: masaTahanTolak ?? this.masaTahanTolak,
      persenSisih: persenSisih ?? this.persenSisih,
      ambang: ambang ?? this.ambang,
    );
  }
}
