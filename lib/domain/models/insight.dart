/// Jenis kabar: menentukan ikon dan pengelompokan.
enum JenisInsight { stok, kas, pesanan, tabungan, omzet, mulai, tips }

/// Seberapa mendesak. Urutan enum = urutan prioritas tampil.
enum TingkatInsight { penting, perhatian, info }

/// Ke mana tombol di kartu membawa pengguna.
enum AksiInsight {
  tidakAda,
  tinjauRestok,
  bukaPesanan,
  bukaTabungan,
  tambahProduk,
  catatPenjualan,
  bukaNapas,
}

T _cari<T extends Enum>(List<T> nilai, Object? nama, T bawaan) {
  for (final e in nilai) {
    if (e.name == nama) return e;
  }
  return bawaan;
}

/// DATA INFORMASI: satu kabar atau peringatan untuk pemilik usaha.
class Insight {
  const Insight({
    required this.id,
    required this.judul,
    required this.isi,
    required this.jenis,
    required this.tingkat,
    this.aksi = AksiInsight.tidakAda,
  });

  factory Insight.fromJson(Map<String, dynamic> json) {
    return Insight(
      id: json['id'] as String,
      judul: json['judul'] as String,
      isi: json['isi'] as String,
      jenis: _cari(JenisInsight.values, json['jenis'], JenisInsight.tips),
      tingkat:
          _cari(TingkatInsight.values, json['tingkat'], TingkatInsight.info),
      aksi: _cari(AksiInsight.values, json['aksi'], AksiInsight.tidakAda),
    );
  }

  final String id;
  final String judul;
  final String isi;
  final JenisInsight jenis;
  final TingkatInsight tingkat;
  final AksiInsight aksi;
}