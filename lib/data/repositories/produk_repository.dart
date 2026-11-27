import 'package:flutter/foundation.dart';

import '../../domain/models/produk.dart';
import '../services/dagira_service.dart';

/// REPOSITORY data utama. ChangeNotifier karena stok berubah saat
/// pesanan diterima, dan Beranda serta Daftar harus ikut diperbarui.
class ProdukRepository extends ChangeNotifier {
  ProdukRepository(this._service);

  final DagiraService _service;
  List<Produk> _daftar = const [];
  Future<void>? _pemuatan;

  List<Produk> get semua => List.unmodifiable(_daftar);

  /// Produk yang tidak diarsipkan (tampil di kasir, robot, daftar).
  List<Produk> get aktif => _daftar.where((p) => p.aktif).toList();

  /// Kategori unik, urut sesuai kemunculan.
  List<String> get kategori {
    final hasil = <String>[];
    for (final p in _daftar) {
      if (p.aktif && !hasil.contains(p.kategori)) hasil.add(p.kategori);
    }
    return hasil;
  }

  List<Produk> byKategori(String kategori) =>
      _daftar.where((p) => p.aktif && p.kategori == kategori).toList();

  /// Produk yang hampir habis, paling mendesak di atas.
  List<Produk> get menipis {
    final hasil = _daftar.where((p) => p.aktif && p.menipis).toList();
    hasil.sort((a, b) => a.sisaHari!.compareTo(b.sisaHari!));
    return hasil;
  }

  Produk? cari(String id) {
    for (final p in _daftar) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Aman dipanggil berkali-kali dari banyak ViewModel: data hanya
  /// diambil sekali kecuali [paksa] true.
  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    try {
      final data = await _service.ambilProduk();
      _daftar = data.map(Produk.fromJson).toList();
      notifyListeners();
    } catch (_) {
      _pemuatan = null; // izinkan coba lagi
      rethrow;
    }
  }

  /// ID unik untuk produk baru.
  String idBaru() => 'p${DateTime.now().microsecondsSinceEpoch}';

  /// Apakah ada produk AKTIF dengan nama yang sama (tanpa peduli huruf
  /// besar/kecil). [kecuali] = id produk yang sedang diedit.
  bool namaSudahAda(String nama, {String? kecuali}) {
    final n = nama.trim().toLowerCase();
    return _daftar.any(
        (p) => p.aktif && p.id != kecuali && p.nama.trim().toLowerCase() == n);
  }

  void tambah(Produk p) {
    _daftar = [..._daftar, p];
    notifyListeners();
  }

  void perbarui(Produk p) {
    _daftar = [for (final x in _daftar) x.id == p.id ? p : x];
    notifyListeners();
  }

  /// Menyembunyikan produk dari daftar dan robot. Riwayat tetap ada.
  void arsipkan(String id) {
    final p = cari(id);
    if (p == null) return;
    perbarui(p.copyWith(aktif: false));
  }

  /// Tambah ([delta] positif) atau kurangi ([delta] negatif) stok.
  void ubahStok(String id, int delta) {
    final i = _daftar.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final lama = _daftar[i];
    final baru = lama.copyWith(stok: (lama.stok + delta).clamp(0, 1 << 30));
    _daftar = [..._daftar]..[i] = baru;
    notifyListeners();
  }

  // BARU ---------------------------------------------------------- foto
  Uint8List? fotoSegera(String id) => _service.fotoDiCache(id);
  Future<Uint8List?> ambilFoto(String id) => _service.ambilFoto(id);
  Future<void> simpanFoto(String id, Uint8List bytes) =>
      _service.simpanFoto(id, bytes);
  Future<void> hapusFoto(String id) => _service.hapusFoto(id);
}