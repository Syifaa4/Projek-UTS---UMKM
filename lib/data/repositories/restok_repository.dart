import 'package:flutter/foundation.dart';

import '../../domain/format_rupiah.dart';
import '../../domain/models/pesanan_restok.dart';
import '../../domain/models/produk.dart';
import '../../domain/models/rekomendasi.dart';
import '../../domain/restock_calculator.dart';
import '../../domain/tanggal.dart';
import 'keuangan_repository.dart';
import 'pesanan_repository.dart';
import 'produk_repository.dart';
import 'profil_repository.dart';
import 'riwayat_repository.dart';
import 'supplier_repository.dart';

class StokInfo {
  const StokInfo(this.produk, this.hasil);
  final Produk produk;
  final RestockResult hasil;
}

/// REPOSITORY Asisten Restok (robot).
/// Robot MENYIAPKAN rekomendasi; pemilik yang MEMUTUSKAN (setujui/tolak).
/// Setuju => dibuatkan pesanan di Checklist + transaksi terencana.
class RestokRepository extends ChangeNotifier {
  RestokRepository({
    required this.produk,
    required this.supplier,
    required this.keuangan,
    required this.pesanan,
    required this.profil,
    required this.riwayat,
  });

  final ProdukRepository produk;
  final SupplierRepository supplier;
  final KeuanganRepository keuangan;
  final PesananRepository pesanan;
  final ProfilRepository profil;
  final RiwayatRepository riwayat;

  List<Rekomendasi> _rekom = [];
  DateTime? terakhirRobot;
  int _seq = 0;

  List<Rekomendasi> get semua => List.unmodifiable(_rekom);

  List<Rekomendasi> daftar(StatusRekomendasi s) =>
      _rekom.where((r) => r.status == s).toList();

  List<Rekomendasi> get menunggu => daftar(StatusRekomendasi.menunggu);

  int get estimasiBiayaMenunggu =>
      menunggu.fold<int>(0, (a, r) => a + r.total);

  // ----------------------------------------------------- hitungan

  RestockResult hitung(Produk p) {
    var total7 = 0, qtyHariIni = 0;
    final hariAda = <String>{};
    final batas7 = hariLalu(6);
    final sekarang = hariIni();
    for (final s in keuangan.penjualan) {
      if (s.produkId != p.id) continue;
      hariAda.add('${s.tgl.year}-${s.tgl.month}-${s.tgl.day}');
      if (!s.tgl.isBefore(batas7)) total7 += s.qty;
      if (hariSama(s.tgl, sekarang)) qtyHariIni += s.qty;
    }
    final kas = keuangan.kasTersedia < 0 ? 0 : keuangan.kasTersedia;
    final a = profil.pengaturan;
    return const RestockCalculator().hitung(RestockInput(
      stokSekarang: p.stok.toDouble(),
      totalJual7Hari: total7.toDouble(),
      hariDataTersedia: hariAda.length,
      penjualanHariIni: qtyHariIni.toDouble(),
      leadTimeHari: p.leadTime,
      hariCadangan: p.hariCadangan,
      hariCakupan: a.hariCakupan,
      kelipatanPesan: p.kelipatan,
      hargaBeli: p.hargaBeli.toDouble(),
      kasTersedia: kas.toDouble(),
      ambangLonjakan: a.ambang,
    ));
  }

  /// Produk aktif yang sudah punya data jual, paling mendesak di atas.
  List<StokInfo> get stokMenipis {
    final hasil = <StokInfo>[];
    for (final p in produk.aktif) {
      final r = hitung(p);
      if (r.sisaHariStok != null) hasil.add(StokInfo(p, r));
    }
    hasil.sort((a, b) => a.hasil.sisaHariStok!.compareTo(b.hasil.sisaHariStok!));
    return hasil;
  }

  // ---------------------------------------------------------- robot

  bool _sudahDiterima(Rekomendasi r) {
    final id = r.pesananId;
    if (id == null) return false;
    return pesanan.cari(id)?.selesai ?? false;
  }

  /// Menghitung semua produk dan membuat rekomendasi baru.
  /// Mengembalikan jumlah rekomendasi baru.
  int jalankanRobot() {
    var baru = 0;
    final a = profil.pengaturan;
    for (final p in produk.aktif) {
      final r = hitung(p);
      if (r.status == RestockStatus.dataBelumCukup) {
        riwayat.catat('Hitung restok', '${p.nama}: data belum cukup',
            unik: true);
        continue;
      }
      if (r.status == RestockStatus.jarangLaku) {
        riwayat.catat(
            'Hitung restok', '${p.nama}: jarang laku, tidak direkomendasikan',
            unik: true);
        continue;
      }
      if (!r.perluKartuKeputusan) continue;

      final ganda = _rekom.any((x) =>
          x.produkId == p.id &&
          (x.status == StatusRekomendasi.menunggu ||
              (x.status == StatusRekomendasi.disetujui &&
                  !_sudahDiterima(x))));
      if (ganda) {
        riwayat.catat('Rekomendasi ganda dilewati', p.nama, unik: true);
        continue;
      }

      final ditahan = _rekom.any((x) {
        final w = x.waktuTolak;
        if (x.produkId != p.id ||
            x.status != StatusRekomendasi.ditolak ||
            w == null) {
          return false;
        }
        final hari = hariIni().difference(DateTime(w.year, w.month, w.day));
        return hari.inDays < a.masaTahanTolak;
      });
      if (ditahan) {
        riwayat.catat('Rekomendasi ditahan', '${p.nama}: baru ditolak',
            unik: true);
        continue;
      }

      final sp = supplier.cari(p.supplierId);
      if (sp == null || sp.wa.isEmpty) {
        // Tetap dibuatkan usulan; nomor WhatsApp diisi saat memesan.
        riwayat.catat(
            'Nomor supplier belum diisi', '${p.nama}: diisi saat memesan',
            unik: true);
      }
      if (r.lonjakan) {
        riwayat.catat('Lonjakan penjualan',
            '${p.nama}: jumlah tidak dinaikkan otomatis',
            unik: true);
      }
      _rekom = [
        ..._rekom,
        Rekomendasi(
          id: 'r${++_seq}',
          produkId: p.id,
          qty: r.jumlahUsulan,
          harga: p.hargaBeli,
          sisaHari: r.sisaHariStok ?? 0,
          lonjakan: r.lonjakan,
          tgl: DateTime.now(),
        ),
      ];
      baru++;
    }
    terakhirRobot = DateTime.now();
    riwayat.catat('Robot restok', '$baru rekomendasi baru');
    notifyListeners();
    return baru;
  }

  // ------------------------------------------------- keputusan pemilik

  Rekomendasi? cari(String id) {
    for (final r in _rekom) {
      if (r.id == id) return r;
    }
    return null;
  }

  void _ganti(Rekomendasi baru) {
    _rekom = [for (final r in _rekom) r.id == baru.id ? baru : r];
    notifyListeners();
  }

  void ubahQty(String id, int qty) {
    final r = cari(id);
    if (r == null || qty < 1) return;
    _ganti(r.copyWith(qty: qty));
  }

  /// Setuju: membuat pesanan di Checklist dan transaksi terencana.
  PesananRestok? setujui(String id) {
    final r = cari(id);
    if (r == null) return null;
    final p = produk.cari(r.produkId);
    if (p == null) return null;
    final sp = supplier.cari(p.supplierId);

    final trx = keuangan.buatTransaksi(
      masuk: false,
      kategori: 'Belanja Stok',
      ket: 'Pesanan ${p.nama} ${r.qty} ${p.satuan}',
      nominal: r.total,
      direncanakan: true,
    );
    keuangan.tambahTransaksi(trx);

    final o = PesananRestok(
      id: pesanan.idBaru(),
      produkId: p.id,
      namaProduk: p.nama,
      emoji: p.emoji,
      supplier: sp?.nama ?? '-',
      satuan: p.satuan,
      qty: r.qty,
      hargaSatuan: r.harga,
      tanggal: DateTime.now(),
      trxId: trx.id,
    );
    pesanan.tambah(o);

    _ganti(r.copyWith(status: StatusRekomendasi.disetujui, pesananId: o.id));
    riwayat.catat(
        'Keputusan pemilik',
        'Setuju pesan ${p.nama} ${r.qty} ${p.satuan}. '
            'Masuk checklist, transaksi direncanakan ${formatRupiah(r.total)}');
    return o;
  }

  void tolak(String id, String alasan) {
    final r = cari(id);
    if (r == null) return;
    _ganti(r.copyWith(
        status: StatusRekomendasi.ditolak,
        alasan: alasan,
        waktuTolak: DateTime.now()));
    riwayat.catat(
        'Keputusan pemilik',
        'Tolak ${produk.cari(r.produkId)?.nama ?? ''}: $alasan. '
            'Rekomendasi serupa ditahan ${profil.pengaturan.masaTahanTolak} hari');
  }

  void pulihkan(String id) {
    final r = cari(id);
    if (r == null) return;
    _ganti(r.copyWith(
        status: StatusRekomendasi.menunggu, hapusPenolakan: true));
  }
}
