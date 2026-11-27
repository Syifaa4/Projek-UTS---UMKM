import 'package:flutter/foundation.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/riwayat_repository.dart';
import '../../domain/format_rupiah.dart';
import '../../domain/models/pesanan_restok.dart';

/// ViewModel checklist pesanan. Mencentang = barang diterima:
/// pesanan pindah ke Selesai, stok bertambah, dan uang keluar tercatat.
class ChecklistViewModel extends ChangeNotifier {
  ChecklistViewModel({
    required this.pesanan,
    required this.produk,
    required this.keuangan,
    required this.restok,
    required this.riwayat,
  }) {
    pesanan.addListener(_dariRepository);
  }

  final PesananRepository pesanan;
  final ProdukRepository produk;
  final KeuanganRepository keuangan;
  final RestokRepository restok;
  final RiwayatRepository riwayat;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  List<PesananRestok> get belumSelesai => pesanan.belumSelesai;
  List<PesananRestok> get selesai => pesanan.selesai;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait<void>([pesanan.muat(), produk.muat(), keuangan.muat()]);
    } catch (_) {
      error = 'Daftar pesanan tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Mengembalikan pesan singkat untuk ditampilkan, atau null bila
  /// tidak ada perubahan.
  String? toggle(PesananRestok p, bool nilai) {
    final baru = pesanan.setSelesai(p.id, nilai);
    if (baru == null) return null;
    produk.ubahStok(p.produkId, nilai ? p.qty : -p.qty);
    // Transaksi terencana menjadi nyata saat barang tiba (dan sebaliknya).
    keuangan.setDirencanakan(p.trxId, !nilai, nominal: nilai ? p.total : null);
    riwayat.catat(
        nilai ? 'Barang diterima' : 'Penerimaan dibatalkan',
        '${p.namaProduk} ${nilai ? '+' : '-'}${p.qty} ${p.satuan} '
            '(${formatRupiah(p.total)})');
    restok.jalankanRobot();
    return nilai
        ? 'Diterima: stok ${p.namaProduk} bertambah ${p.qty} ${p.satuan}'
        : 'Dibatalkan: stok ${p.namaProduk} dikurangi ${p.qty} ${p.satuan}';
  }

  void _dariRepository() => notifyListeners();

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    pesanan.removeListener(_dariRepository);
    super.dispose();
  }
}
