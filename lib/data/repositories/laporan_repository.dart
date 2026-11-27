import '../../domain/format_rupiah.dart';
import '../../domain/models/produk.dart';
import 'keuangan_repository.dart';
import 'produk_repository.dart';
import 'restok_repository.dart';

class ProdukTerlaris {
  const ProdukTerlaris(this.produk, this.qty, this.omzet);
  final Produk produk;
  final int qty;
  final int omzet;
}

/// REPOSITORY laporan: data turunan (dibaca dari repository lain,
/// tidak menyimpan data sendiri).
class LaporanRepository {
  const LaporanRepository({
    required this.keuangan,
    required this.produk,
    required this.restok,
  });

  final KeuanganRepository keuangan;
  final ProdukRepository produk;
  final RestokRepository restok;

  int get untung7 => keuangan.untung7(produk.cari);

  List<ProdukTerlaris> terlaris({int batas = 3}) {
    final qty = keuangan.qtyPerProduk7();
    final omzet = keuangan.omzetPerProduk7();
    final hasil = <ProdukTerlaris>[];
    qty.forEach((id, q) {
      final p = produk.cari(id);
      if (p != null) hasil.add(ProdukTerlaris(p, q, omzet[id] ?? 0));
    });
    hasil.sort((a, b) => b.qty.compareTo(a.qty));
    return hasil.take(batas).toList();
  }

  /// Narasi laporan dari template (tempat sambungan AI opsional).
  String get cerita {
    if (keuangan.omzet7 == 0 && produk.semua.isEmpty) {
      return 'Belum ada penjualan tercatat. Tambahkan produk dan catat '
          'penjualan pertamamu, ringkasan pekan ini akan muncul di sini.';
    }
    final t = terlaris();
    final g = keuangan.pertumbuhan;
    final b = StringBuffer('Pekan ini omzet toko '
        '${formatRupiah(keuangan.omzet7)} dengan untung kasar '
        '${formatRupiah(untung7)}.');
    if (t.isNotEmpty) {
      b.write(' ${t.first.produk.nama} paling laris '
          '(${t.first.qty} ${t.first.produk.satuan}).');
    }
    if (g != null) {
      b.write(g >= 0
          ? ' Omzet naik ${g.round()}% dari pekan lalu.'
          : ' Omzet turun ${g.abs().round()}% dari pekan lalu.');
    }
    final k = restok.menunggu.length;
    if (k > 0) b.write(' Ada $k rekomendasi restok menunggu keputusan Anda.');
    return b.toString();
  }
}
