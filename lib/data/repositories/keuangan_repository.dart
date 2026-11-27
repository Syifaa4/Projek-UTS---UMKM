import 'package:flutter/foundation.dart';

import '../../domain/models/penjualan.dart';
import '../../domain/models/produk.dart';
import '../../domain/models/transaksi.dart';
import '../../domain/tanggal.dart';
import '../services/dagira_service.dart';
import 'profil_repository.dart';
import 'tabungan_repository.dart';

/// REPOSITORY uang: transaksi, penjualan, saldo, dan kas yang tersedia.
class KeuanganRepository extends ChangeNotifier {
  KeuanganRepository(this._service, this._profil, this._tabungan) {
    _profil.addListener(_teruskan);
    _tabungan.addListener(_teruskan);
  }

  final DagiraService _service;
  final ProfilRepository _profil;
  final TabunganRepository _tabungan;

  List<Penjualan> _penjualan = const [];
  List<Transaksi> _transaksi = const [];
  Future<void>? _pemuatan;
  int _seq = 100;

  List<Penjualan> get penjualan => List.unmodifiable(_penjualan);
  List<Transaksi> get transaksi => List.unmodifiable(_transaksi);

  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    try {
      final hasil = await Future.wait<List<Map<String, dynamic>>>([
        _service.ambilPenjualan(),
        _service.ambilTransaksi(),
      ]);
      _penjualan = hasil[0].map(Penjualan.fromJson).toList();
      _transaksi = hasil[1].map(Transaksi.fromJson).toList();
      notifyListeners();
    } catch (_) {
      _pemuatan = null;
      rethrow;
    }
  }

  // ---------------------------------------------------------- kas

  int get saldo {
    var t = _profil.pengaturan.saldoAwal;
    for (final x in _transaksi) {
      if (x.direncanakan) continue;
      t += x.masuk ? x.nominal : -x.nominal;
    }
    return t;
  }

  int get rencanaKeluar => _transaksi
      .where((x) => x.direncanakan && !x.masuk)
      .fold<int>(0, (a, x) => a + x.nominal);

  int get totalTabungan => _tabungan.totalTerkumpul;

  /// Uang yang masih bisa dialokasikan ke pos tabungan baru
  /// (saldo dikurangi dana yang sudah dialokasikan).
  int get bisaDialokasikan {
    final v = saldo - totalTabungan;
    return v < 0 ? 0 : v;
  }

  /// Uang yang boleh dipakai belanja: saldo dikurangi pesanan terencana,
  /// batas aman, dan dana tabungan yang terkunci.
  int get kasTersedia =>
      saldo - rencanaKeluar - _profil.pengaturan.batasAman - totalTabungan;

  int get masukHariIni => _transaksi
      .where((x) => x.masuk && !x.direncanakan && hariSama(x.tgl, hariIni()))
      .fold<int>(0, (a, x) => a + x.nominal);

  int get keluarHariIni => _transaksi
      .where((x) => !x.masuk && !x.direncanakan && hariSama(x.tgl, hariIni()))
      .fold<int>(0, (a, x) => a + x.nominal);

  // ------------------------------------------------------- laporan

  int omzetHari(DateTime d) {
    var t = 0;
    for (final s in _penjualan) {
      if (hariSama(s.tgl, d)) t += s.nominal;
    }
    for (final x in _transaksi) {
      if (x.masuk && x.kategori == 'Omzet harian' && hariSama(x.tgl, d)) {
        t += x.nominal;
      }
    }
    return t;
  }

  int _omzetRentang(int dari, int sampai) {
    var t = 0;
    for (var i = dari; i <= sampai; i++) {
      t += omzetHari(hariLalu(i));
    }
    return t;
  }

  int get omzet7 => _omzetRentang(0, 6);

  /// Persen naik/turun dibanding pekan lalu; null jika pekan lalu kosong.
  double? get pertumbuhan {
    final lalu = _omzetRentang(7, 13);
    return lalu == 0 ? null : (omzet7 - lalu) / lalu * 100;
  }

  bool _dalam7(DateTime t) => !t.isBefore(hariLalu(6));

  /// Untung kasar 7 hari. [cariProduk] untuk mengetahui harga beli.
  int untung7(Produk? Function(String id) cariProduk) {
    var t = 0;
    for (final s in _penjualan) {
      if (!_dalam7(s.tgl)) continue;
      t += s.nominal - s.qty * (cariProduk(s.produkId)?.hargaBeli ?? 0);
    }
    return t;
  }

  int get keluar7 => _transaksi
      .where((x) => !x.masuk && !x.direncanakan && _dalam7(x.tgl))
      .fold<int>(0, (a, x) => a + x.nominal);

  /// Total terjual 7 hari terakhir per produk.
  Map<String, int> qtyPerProduk7() {
    final hasil = <String, int>{};
    for (final s in _penjualan) {
      if (!_dalam7(s.tgl)) continue;
      hasil[s.produkId] = (hasil[s.produkId] ?? 0) + s.qty;
    }
    return hasil;
  }

  Map<String, int> omzetPerProduk7() {
    final hasil = <String, int>{};
    for (final s in _penjualan) {
      if (!_dalam7(s.tgl)) continue;
      hasil[s.produkId] = (hasil[s.produkId] ?? 0) + s.nominal;
    }
    return hasil;
  }

  // ------------------------------------------------------ pencatatan

  String idBaru(String prefix) => '$prefix${++_seq}';

  Transaksi buatTransaksi({
    required bool masuk,
    required String kategori,
    required String ket,
    required int nominal,
    bool direncanakan = false,
    List<RincianTransaksi> rincian = const [],
  }) {
    return Transaksi(
      id: idBaru('t'),
      tgl: DateTime.now(),
      masuk: masuk,
      kategori: kategori,
      ket: ket,
      nominal: nominal,
      direncanakan: direncanakan,
      rincian: rincian,
    );
  }

  /// Transaksi yang sudah terjadi, terbaru di atas (untuk Riwayat).
  List<Transaksi> get riwayatTransaksi {
    final l = _transaksi.where((x) => !x.direncanakan).toList();
    l.sort((a, b) => b.tgl.compareTo(a.tgl));
    return l;
  }

  void tambahTransaksi(Transaksi t) {
    _transaksi = [..._transaksi, t];
    notifyListeners();
  }

  /// Mencatat penjualan barang. Mengembalikan transaksi (struk) yang
  /// tersimpan, atau null jika [baris] kosong.
  Transaksi? catatPenjualan(List<Penjualan> baris,
      {List<RincianTransaksi> rincian = const []}) {
    if (baris.isEmpty) return null;
    final total = baris.fold<int>(0, (a, b) => a + b.nominal);
    final item = baris.fold<int>(0, (a, b) => a + b.qty);
    final trx = buatTransaksi(
      masuk: true,
      kategori: 'Penjualan',
      ket: '$item barang',
      nominal: total,
      rincian: rincian,
    );
    _penjualan = [..._penjualan, ...baris];
    _transaksi = [..._transaksi, trx];
    notifyListeners();
    return trx;
  }

  Transaksi catatPengeluaran(int n, String kategori, String ket) {
    final trx = buatTransaksi(
      masuk: false,
      kategori: kategori,
      ket: ket.isEmpty ? kategori : ket,
      nominal: n,
    );
    tambahTransaksi(trx);
    return trx;
  }

  Transaksi catatOmzet(int n) {
    final trx = buatTransaksi(
      masuk: true,
      kategori: 'Omzet harian',
      ket: 'Omzet saja (stok tidak berubah)',
      nominal: n,
    );
    tambahTransaksi(trx);
    return trx;
  }

  /// Mengubah status "terencana" sebuah transaksi (mis. saat barang tiba).
  void setDirencanakan(String id, bool nilai, {int? nominal}) {
    if (id.isEmpty) return;
    _transaksi = [
      for (final x in _transaksi)
        x.id == id ? x.copyWith(direncanakan: nilai, nominal: nominal) : x,
    ];
    notifyListeners();
  }

  void _teruskan() => notifyListeners();

  @override
  void dispose() {
    _profil.removeListener(_teruskan);
    _tabungan.removeListener(_teruskan);
    super.dispose();
  }
}
