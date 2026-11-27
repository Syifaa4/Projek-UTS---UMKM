import 'package:flutter/foundation.dart';

import '../../domain/napas_usaha.dart';
import '../../domain/tanggal.dart';
import 'keuangan_repository.dart';
import 'pesanan_repository.dart';
import 'produk_repository.dart';
import 'profil_repository.dart';
import 'restok_repository.dart';

/// REPOSITORY turunan: membaca repository lain, tidak menyimpan data sendiri.
/// Menyusun belanja terjadwal lalu memanggil kalkulator [hitungNapas].
class NapasRepository {
  const NapasRepository({
    required this.keuangan,
    required this.profil,
    required this.pesanan,
    required this.produk,
    required this.restok,
  });

  final KeuanganRepository keuangan;
  final ProfilRepository profil;
  final PesananRepository pesanan;
  final ProdukRepository produk;
  final RestokRepository restok;

  /// Sumber perubahan yang perlu didengar ViewModel.
  List<Listenable> get sumber => [keuangan, pesanan, produk, restok, profil];

  Future<void> muat() => Future.wait<void>(
      [keuangan.muat(), pesanan.muat(), produk.muat()]);

  bool get bolehLihat => profil.izin.lihatSaldoDanUntung;
  int get jumlahUsulan => restok.menunggu.length;
  int get totalUsulan => restok.estimasiBiayaMenunggu;

  /// [denganUsulan] true = simulasi: semua usulan robot dianggap disetujui.
  HasilNapas hitung({bool denganUsulan = false}) => hitungNapas(
        transaksi: keuangan.transaksi,
        saldo: keuangan.saldo,
        batasAman: profil.pengaturan.batasAman,
        belanja: _belanja(denganUsulan),
      );

  int _lead(String produkId) {
    final l = produk.cari(produkId)?.leadTime ?? 2;
    return l < 1 ? 1 : l;
  }

  List<BelanjaTerjadwal> _belanja(bool denganUsulan) {
    final hasil = <BelanjaTerjadwal>[];
    final hariIniAwal = hariIni();

    // Pesanan berjalan: dibayar saat barang tiba (sisa waktu tunggu).
    for (final o in pesanan.belumSelesai) {
      final tglPesan = DateTime(o.tanggal.year, o.tanggal.month, o.tanggal.day);
      final sisa = _lead(o.produkId) - hariIniAwal.difference(tglPesan).inDays;
      hasil.add(BelanjaTerjadwal(
          hari: sisa < 1 ? 1 : sisa, nominal: o.total, ket: o.namaProduk));
    }

    if (denganUsulan) {
      for (final r in restok.menunggu) {
        hasil.add(BelanjaTerjadwal(
          hari: _lead(r.produkId),
          nominal: r.total,
          ket: produk.cari(r.produkId)?.nama ?? '',
        ));
      }
    }
    return hasil;
  }
}