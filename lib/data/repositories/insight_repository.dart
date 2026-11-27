import 'package:flutter/foundation.dart';

import '../../domain/insight_builder.dart';
import '../../domain/models/insight.dart';
import '../../domain/saran_tabungan.dart';
import '../../domain/tanggal.dart';
import '../../domain/tingkat_stok.dart';
import '../services/dagira_service.dart';
import 'keuangan_repository.dart';
import 'napas_repository.dart';
import 'pesanan_repository.dart';
import 'produk_repository.dart';
import 'profil_repository.dart';
import 'restok_repository.dart';
import 'tabungan_repository.dart';

/// REPOSITORY data informasi.
/// - Peringatan: dihitung dari repository lain (selalu mengikuti data terbaru).
/// - Tips: dibaca dari Service.
class InsightRepository extends ChangeNotifier {
  InsightRepository({
    required this.service,
    required this.profil,
    required this.produk,
    required this.keuangan,
    required this.restok,
    required this.pesanan,
    required this.tabungan,
    required this.napas,
  }) {
    for (final s in _sumber) {
      s.addListener(_dariRepository);
    }
  }

  final DagiraService service;
  final ProfilRepository profil;
  final ProdukRepository produk;
  final KeuanganRepository keuangan;
  final RestokRepository restok;
  final PesananRepository pesanan;
  final TabunganRepository tabungan;
  final NapasRepository napas;

  List<Insight> _tips = const [];
  List<Insight>? _peringatan;
  Future<void>? _pemuatan;

  List<Listenable> get _sumber =>
      [profil, produk, keuangan, restok, pesanan, tabungan];

  /// Peringatan dari data usaha, paling mendesak di atas.
  List<Insight> get peringatan => _peringatan ??= bangunInsight(_kondisi());

  List<Insight> get tips => List.unmodifiable(_tips);

  int get jumlahPerluPerhatian =>
      peringatan.where((i) => i.tingkat != TingkatInsight.info).length;

  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    try {
      final data = await service.ambilInsight();
      _tips = data.map(Insight.fromJson).toList();
      notifyListeners();
    } catch (_) {
      _pemuatan = null;
      rethrow;
    }
  }

  KondisiUsaha _kondisi() {
    final info = restok.stokMenipis;
    final stok = <StokGenting>[];
    for (final x in info) {
      final t = tingkatStok(x.hasil);
      if (t == TingkatStok.kritis || t == TingkatStok.waspada) {
        stok.add(StokGenting(
          produkId: x.produk.id,
          nama: x.produk.nama,
          stok: x.produk.stok,
          satuan: x.produk.satuan,
          sisaHari: x.hasil.sisaHariStok!,
          kritis: t == TingkatStok.kritis,
        ));
      }
    }

    final belum = pesanan.belumSelesai;
    final hari0 = hariIni();
    final tertua = belum.fold<int>(0, (a, p) {
      final d = DateTime(p.tanggal.year, p.tanggal.month, p.tanggal.day);
      final h = hari0.difference(d).inDays;
      return h > a ? h : a;
    });

    final target = <TargetMenipis>[];
    for (final t in tabungan.semua) {
      final sisa = sisaHariTenggat(t);
      final kurang = t.target - t.terkumpul;
      if (sisa == null || kurang <= 0) continue;
      target.add(TargetMenipis(
          id: t.id, nama: t.nama, sisaHari: sisa, kurang: kurang));
    }

    final napasUsaha = napas.hitung();

    return KondisiUsaha(
      adaProduk: produk.aktif.isNotEmpty,
      terhitung: info.length,
      stok: stok,
      bolehLihatUang: profil.izin.lihatSaldoDanUntung,
      kasTersedia: keuangan.kasTersedia,
      biayaUsulan: restok.estimasiBiayaMenunggu,
      pesananTertunda: belum.length,
      hariPesananTertua: tertua,
      target: target,
      pertumbuhan: keuangan.pertumbuhan,
      statusNapas: napasUsaha.status,
      napasHari: napasUsaha.napasHari,
      hariHabis: napasUsaha.hariHabis,
    );
  }

  void _dariRepository() {
    _peringatan = null; // hitung ulang saat dibaca berikutnya
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _sumber) {
      s.removeListener(_dariRepository);
    }
    super.dispose();
  }
}