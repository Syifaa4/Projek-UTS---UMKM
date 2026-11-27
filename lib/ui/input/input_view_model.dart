import 'package:flutter/foundation.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/riwayat_repository.dart';
import '../../domain/format_rupiah.dart';
import '../../domain/models/penjualan.dart';
import '../../domain/models/produk.dart';
import '../../domain/models/transaksi.dart';
import '../../domain/tanggal.dart';

/// ViewModel halaman Catat: penjualan, pengeluaran, dan omzet saja.
/// Setelah mencatat, robot menghitung ulang kebutuhan restok.
class InputViewModel extends ChangeNotifier {
  InputViewModel({
    required this.produk,
    required this.keuangan,
    required this.restok,
    required this.riwayat,
  }) {
    produk.addListener(_dariRepository);
    keuangan.addListener(_dariRepository);
  }

  final ProdukRepository produk;
  final KeuanganRepository keuangan;
  final RestokRepository restok;
  final RiwayatRepository riwayat;

  bool isLoading = false;
  String? error;
  bool _disposed = false;
  final Map<String, int> _qty = {};

  static const kategoriPengeluaran = [
    'Transportasi',
    'Listrik & Air',
    'Gaji / Upah',
    'Kemasan',
    'Belanja Stok',
    'Lainnya',
  ];

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait<void>([produk.muat(), keuangan.muat()]);
    } catch (_) {
      error = 'Data produk tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<Produk> get produkAktif => produk.aktif;
  int qty(String id) => _qty[id] ?? 0;

  int get jumlahItem {
    var n = 0;
    for (final p in produkAktif) {
      n += qty(p.id);
    }
    return n;
  }

  int get total {
    var t = 0;
    for (final p in produkAktif) {
      t += qty(p.id) * p.hargaJual;
    }
    return t;
  }

  /// Mengembalikan pesan bila ditolak (mis. melebihi stok), atau null.
  String? ubahQty(Produk p, int delta) {
    final sekarang = qty(p.id);
    if (delta > 0 && sekarang >= p.stok) {
      return 'Stok ${p.nama} tinggal ${p.stok} ${p.satuan}. '
          'Koreksi stok di menu Produk jika tidak sesuai.';
    }
    if (sekarang + delta < 0) return null;
    _qty[p.id] = sekarang + delta;
    notifyListeners();
    return null;
  }

  List<RincianTransaksi> _rincianDipilih() => [
        for (final p in produkAktif)
          if (qty(p.id) > 0)
            RincianTransaksi(
                nama: p.nama,
                qty: qty(p.id),
                harga: p.hargaJual,
                satuan: p.satuan),
      ];

  /// Struk sementara untuk diperiksa sebelum disimpan (belum mengubah apa pun).
  Transaksi? draftPenjualan() {
    final r = _rincianDipilih();
    if (r.isEmpty) return null;
    return Transaksi(
      id: '',
      tgl: DateTime.now(),
      masuk: true,
      kategori: 'Penjualan',
      ket: '$jumlahItem barang',
      nominal: total,
      rincian: r,
    );
  }

  Transaksi draftPengeluaran(int nominal, String kategori, String ket) =>
      Transaksi(
        id: '',
        tgl: DateTime.now(),
        masuk: false,
        kategori: kategori,
        ket: ket.isEmpty ? kategori : ket,
        nominal: nominal,
      );

  Transaksi draftOmzet(int nominal) => Transaksi(
        id: '',
        tgl: DateTime.now(),
        masuk: true,
        kategori: 'Omzet harian',
        ket: 'Omzet saja (stok tidak berubah)',
        nominal: nominal,
      );

  /// Menyimpan penjualan: stok berkurang, saldo bertambah.
  /// Mengembalikan struk yang tersimpan (null jika tidak ada yang dipilih).
  Transaksi? simpanPenjualan() {
    final rincian = _rincianDipilih();
    final baris = <Penjualan>[];
    for (final p in produkAktif) {
      final q = qty(p.id);
      if (q <= 0) continue;
      baris.add(Penjualan(
          tgl: hariIni(), produkId: p.id, qty: q, nominal: q * p.hargaJual));
    }
    if (baris.isEmpty) return null;
    final item = baris.fold<int>(0, (a, b) => a + b.qty);
    for (final b in baris) {
      produk.ubahStok(b.produkId, -b.qty);
    }
    final trx = keuangan.catatPenjualan(baris, rincian: rincian);
    riwayat.catat('Buku harian',
        'Penjualan $item barang ${formatRupiah(trx?.nominal ?? 0)} dicatat. Stok dan saldo diperbarui');
    restok.jalankanRobot();
    _qty.clear();
    notifyListeners();
    return trx;
  }

  Transaksi simpanPengeluaran(int nominal, String kategori, String ket) {
    final trx = keuangan.catatPengeluaran(nominal, kategori, ket);
    riwayat.catat('Buku harian',
        'Pengeluaran ${formatRupiah(nominal)} ($kategori) dicatat');
    restok.jalankanRobot();
    return trx;
  }

  Transaksi simpanOmzet(int nominal) {
    final trx = keuangan.catatOmzet(nominal);
    riwayat.catat('Buku harian',
        'Omzet ${formatRupiah(nominal)} dicatat tanpa mengubah stok');
    restok.jalankanRobot();
    return trx;
  }

  /// Riwayat transaksi untuk tab Riwayat. [semuaJenis] false = hanya uang masuk.
  List<Transaksi> riwayatTransaksi({required bool semuaJenis}) {
    final l = keuangan.riwayatTransaksi;
    return semuaJenis ? l : l.where((t) => t.masuk).toList();
  }

  /// Tebakan kategori dari kata kunci (cadangan non-AI).
  static String? tebakKategori(String teks) {
    final s = teks.toLowerCase();
    const peta = {
      'Transportasi': ['bensin', 'ojek', 'parkir', 'tol', 'antar'],
      'Listrik & Air': ['listrik', 'token', 'pdam', 'air'],
      'Gaji / Upah': ['gaji', 'upah', 'bon'],
      'Kemasan': ['plastik', 'kardus', 'kantong', 'kemasan'],
      'Belanja Stok': ['kulakan', 'stok', 'beli barang'],
    };
    for (final e in peta.entries) {
      if (e.value.any(s.contains)) return e.key;
    }
    return null;
  }

  void _dariRepository() => notifyListeners();

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    produk.removeListener(_dariRepository);
    keuangan.removeListener(_dariRepository);
    super.dispose();
  }
}
