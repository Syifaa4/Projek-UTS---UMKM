import 'package:flutter/foundation.dart';

import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../domain/models/produk.dart';
import '../../domain/tingkat_stok.dart';

enum FilterStok { semua, menipis, aman }

/// ViewModel daftar produk. Kategori bebas (diketik pengguna), jadi
/// filter berupa chip "Semua" + satu chip per kategori yang ada.
class DaftarProdukViewModel extends ChangeNotifier {
  DaftarProdukViewModel({
    required this.produk,
    required this.supplier,
    required this.restok,
  }) {
    produk.addListener(_dariRepository);
    restok.addListener(_dariRepository);
  }

  final ProdukRepository produk;
  final SupplierRepository supplier;
  final RestokRepository restok;

  bool isLoading = false;
  String? error;
  bool _disposed = false;
  String? _dipilih;
  FilterStok _filter = FilterStok.semua;

  bool get kosong => produk.aktif.isEmpty;

  List<String> get kategori => produk.kategori;

  /// null = tampilkan semua. Jika kategori yang dipilih sudah tidak ada
  /// (mis. produknya diubah), kembali ke semua.
  String? get kategoriAktif {
    final d = _dipilih;
    return (d != null && kategori.contains(d)) ? d : null;
  }

  FilterStok get filter => _filter;

  void pilihFilter(FilterStok f) {
    _filter = f;
    notifyListeners();
  }

  /// Produk pada kategori terpilih (belum disaring status stok).
  List<Produk> get _perKategori {
    final k = kategoriAktif;
    return k == null ? produk.aktif : produk.byKategori(k);
  }

  bool _cocok(FilterStok f, Produk p) {
    final t = statusStok(p);
    return switch (f) {
      FilterStok.semua => true,
      FilterStok.menipis =>
        t == TingkatStok.kritis || t == TingkatStok.waspada,
      FilterStok.aman => t == TingkatStok.aman || t == TingkatStok.belumAda,
    };
  }

  /// Jumlah produk untuk label segmen.
  int jumlah(FilterStok f) => _perKategori.where((p) => _cocok(f, p)).length;

  List<Produk> get produkTampil =>
      _perKategori.where((p) => _cocok(_filter, p)).toList();

  void pilihKategori(String? nilai) {
    _dipilih = nilai;
    notifyListeners();
  }

  String namaSupplier(Produk p) => supplier.cari(p.supplierId)?.nama ?? '-';

  /// Status stok dihitung robot dari data penjualan.
  TingkatStok statusStok(Produk p) => tingkatStok(restok.hitung(p));

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait<void>([produk.muat(), supplier.muat()]);
    } catch (_) {
      error = 'Daftar produk tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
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
    restok.removeListener(_dariRepository);
    super.dispose();
  }
}