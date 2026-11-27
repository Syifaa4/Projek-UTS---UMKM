import 'package:flutter/foundation.dart';

import '../../data/repositories/insight_repository.dart';
import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/laporan_repository.dart';
import '../../data/repositories/napas_repository.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/tabungan_repository.dart';
import '../../domain/models/insight.dart';
import '../../domain/models/pesanan_restok.dart';
import '../../domain/models/rekomendasi.dart';
import '../../domain/napas_usaha.dart';

/// ViewModel Beranda. Menggabungkan BANYAK repository:
/// uang (kas), data utama (stok menipis), data aksi (pesanan), tabungan.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this.profil,
    required this.keuangan,
    required this.produk,
    required this.pesanan,
    required this.restok,
    required this.tabungan,
    required this.insight,
    required this.napas,
    required this.laporan,
  }) {
    for (final s in _sumber) {
      s.addListener(_dariRepository);
    }
  }

  final ProfilRepository profil;
  final KeuanganRepository keuangan;
  final ProdukRepository produk;
  final PesananRepository pesanan;
  final RestokRepository restok;
  final TabunganRepository tabungan;
  final InsightRepository insight;
  final NapasRepository napas;
  final LaporanRepository laporan;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  List<Listenable> get _sumber =>
      [profil, keuangan, produk, pesanan, restok, tabungan, insight];

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait<void>([
        profil.muat(),
        produk.muat(),
        keuangan.muat(),
        pesanan.muat(),
        tabungan.muat(),
        insight.muat(),
      ]);
    } catch (_) {
      error = 'Data tidak bisa diambil. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------ untuk layar

  bool get pemilik => profil.modePemilik;
  bool get adaProduk => produk.aktif.isNotEmpty;
  String get namaDepan => profil.pengaturan.namaPemilik.split(' ').first;
  String get namaUsaha => profil.pengaturan.namaUsaha;

  int get saldo => keuangan.saldo;
  int get kasTersedia => keuangan.kasTersedia;
  int get batasAman => profil.pengaturan.batasAman;
  int get totalTabungan => keuangan.totalTabungan;
  int get rencanaKeluar => keuangan.rencanaKeluar;
  int get masukHariIni => keuangan.masukHariIni;
  int get keluarHariIni => keuangan.keluarHariIni;
  int get untung7 => laporan.untung7;
  String get cerita => laporan.cerita;

  List<Rekomendasi> get rekomMenunggu => restok.menunggu;
  int get estimasiBiaya => restok.estimasiBiayaMenunggu;
  String namaProduk(String id) => produk.cari(id)?.nama ?? '';

  // BARU
  String? fotoUtama(String produkId) => produk.cari(produkId)?.fotoUtama;

  List<StokInfo> get stokMenipis => restok.stokMenipis.take(4).toList();
  List<PesananRestok> get pesananTertunda => pesanan.belumSelesai;
  DateTime? get terakhirRobot => restok.terakhirRobot;

  List<Insight> get perluPerhatian => insight.peringatan
      .where((i) => i.tingkat != TingkatInsight.info)
      .toList();

  HasilNapas get napasUsaha => napas.hitung();

  int get jumlahTujuan => tabungan.semua.length;
  int get totalTarget => tabungan.totalTarget;
  double get persenTabungan => totalTarget == 0
      ? 0.0
      : (totalTabungan / totalTarget).clamp(0.0, 1.0).toDouble();

  int jalankanRobot() => restok.jalankanRobot();

  bool masukPemilik(String pin) => profil.masukPemilik(pin);
  void jadiStaf() => profil.jadiStaf();
  bool get punyaPin => profil.punyaPin;

  void _dariRepository() => notifyListeners();

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _sumber) {
      s.removeListener(_dariRepository);
    }
    super.dispose();
  }
}