/// Empat jenis usaha yang didukung satu mesin hitung modal (HPP).
enum JenisModal { beliJual, diolah, paket, karya }

extension JenisModalInfo on JenisModal {
  String get judul => switch (this) {
        JenisModal.beliJual => 'Beli lalu jual',
        JenisModal.diolah => 'Diolah',
        JenisModal.paket => 'Paket',
        JenisModal.karya => 'Karya satuan',
      };

  String get penjelasan => switch (this) {
        JenisModal.beliJual =>
          'Barang dibeli jadi lalu dijual lagi. Isi total belanja dan ongkirnya, lalu berapa banyak barang yang didapat.',
        JenisModal.diolah =>
          'Bahan dibeli lalu diolah jadi produk, mis. masakan atau minuman. Masukkan semua bahan dan biaya masaknya.',
        JenisModal.paket =>
          'Beberapa barang digabung jadi satu paket. Masukkan modal tiap isi paket dan kemasannya.',
        JenisModal.karya =>
          'Dibuat sendiri satu per satu, mis. kerajinan atau jahitan. Jangan lupa hitung upah kerjamu.',
      };

  String get labelJumlah => switch (this) {
        JenisModal.beliJual => 'Jumlah barang yang dibeli',
        JenisModal.diolah => 'Jadi berapa porsi / buah?',
        JenisModal.paket => 'Jumlah paket yang dibuat',
        JenisModal.karya => 'Jumlah karya jadi',
      };

  /// Contoh isi baris (hanya petunjuk, bukan nilai).
  List<String> get petunjukBaris => switch (this) {
        JenisModal.beliJual => [
            'Harga barang (total)',
            'Ongkir / biaya antar',
            'Biaya lain',
          ],
        JenisModal.diolah => [
            'Bahan utama (mis. ayam 1 kg)',
            'Bumbu dan bahan lain',
            'Minyak, gas, kemasan',
          ],
        JenisModal.paket => ['Isi paket 1', 'Isi paket 2', 'Kemasan / bungkus'],
        JenisModal.karya => [
            'Bahan',
            'Upah kerja (jam x tarif)',
            'Biaya lain',
          ],
      };

  String get satuanBawaan => switch (this) {
        JenisModal.beliJual => 'pcs',
        JenisModal.diolah => 'porsi',
        JenisModal.paket => 'paket',
        JenisModal.karya => 'buah',
      };
}

/// Satu komponen biaya. [biaya] null = harga belum diisi.
class KomponenModal {
  const KomponenModal({required this.nama, this.biaya});

  final String nama;
  final int? biaya;
}

class HasilModal {
  const HasilModal({
    required this.modalTotal,
    required this.jumlahJadi,
    required this.modalPerUnit,
    required this.tanpaHarga,
    required this.jumlahKomponen,
  });

  final int modalTotal;
  final int jumlahJadi;
  final int modalPerUnit;

  /// Nama komponen yang belum ada harganya.
  final List<String> tanpaHarga;
  final int jumlahKomponen;

  /// Siap dipakai: ada komponen, semua berharga, jumlah jadi minimal 1.
  bool get lengkap =>
      jumlahKomponen > 0 && tanpaHarga.isEmpty && jumlahJadi >= 1;
}

/// Menghitung modal per satuan.
/// Baris kosong (tanpa nama dan tanpa biaya) diabaikan. Komponen bernama
/// tanpa biaya ditandai di [HasilModal.tanpaHarga] dan tidak ikut dijumlah.
HasilModal hitungModal({
  required List<KomponenModal> komponen,
  required int jumlahJadi,
}) {
  var total = 0;
  var jumlah = 0;
  final tanpa = <String>[];

  for (final k in komponen) {
    final nama = k.nama.trim();
    final biaya = k.biaya;
    if (nama.isEmpty && biaya == null) continue;
    jumlah++;
    if (biaya == null) {
      tanpa.add(nama);
    } else {
      total += biaya < 0 ? 0 : biaya;
    }
  }

  // Dibulatkan ke rupiah terdekat: 52.500 / 8 = 6.562,5 -> 6.563.
  final perUnit = jumlahJadi < 1 ? 0 : (total / jumlahJadi).round();

  return HasilModal(
    modalTotal: total,
    jumlahJadi: jumlahJadi,
    modalPerUnit: perUnit,
    tanpaHarga: tanpa,
    jumlahKomponen: jumlah,
  );
}

/// Pembulatan harga jual: Rp100 untuk modal kecil, Rp500 selebihnya.
int pembulatanHarga(int modalPerUnit) => modalPerUnit < 2000 ? 100 : 500;

/// Saran harga jual = modal + untung [markupPersen]% dari modal,
/// dibulatkan ke atas. 0 bila modal belum ada.
int saranHargaJual(int modalPerUnit, int markupPersen) {
  if (modalPerUnit <= 0) return 0;
  final mentah = (modalPerUnit * (100 + markupPersen)) / 100;
  final k = pembulatanHarga(modalPerUnit);
  return (mentah / k).ceil() * k;
}

/// Untung dalam persen dari modal. Null bila modal belum ada.
double? markupPersen(int modalPerUnit, int hargaJual) =>
    modalPerUnit <= 0 ? null : (hargaJual - modalPerUnit) / modalPerUnit * 100;

/// Hasil yang dikembalikan layar Hitung modal ke formulir produk.
class PakaiModal {
  const PakaiModal({required this.modal, this.hargaJual});

  final int modal;

  /// Null = pengguna tidak ingin harga jual ikut diisi.
  final int? hargaJual;
}