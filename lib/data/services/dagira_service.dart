import 'dart:convert';
import 'dart:typed_data'; // BARU

import 'package:shared_preferences/shared_preferences.dart';

/// SERVICE: sumber data.
///
/// [demo] = true  -> data contoh (untuk presentasi/tes) dengan jeda buatan.
/// [demo] = false -> usaha BARU yang kosong: tanpa produk, tanpa transaksi,
///                   saldo 0. Semua angka muncul dari yang dicatat pengguna.
///
/// Nanti kelas ini diganti Firestore tanpa mengubah Repository/layar.
class DagiraService {
  DagiraService({
    this.demo = false,
    this.jeda = const Duration(milliseconds: 500),
  });

  final bool demo;
  final Duration jeda;

  Future<T> _tunggu<T>(T Function() isi) async {
    await Future<void>.delayed(jeda);
    return isi();
  }

  Future<Map<String, dynamic>> ambilProfilAwal() => _tunggu(() => demo
      ? {
          'namaUsaha': 'Warung Berkah',
          'jenisUsaha': 'Warung sembako',
          'namaPemilik': 'Bu Sari',
          'saldoAwal': 2000000,
          'sudahOnboarding': true,
          'sudahIntro': true,
          'sudahMasuk': true,
          'batasAman': 300000,
        }
      : <String, dynamic>{});

  // ------------------------------------------------ penyimpanan lokal
  // demo = true  : data contoh tetap, tidak membaca/menulis penyimpanan.
  // demo = false : baca dari perangkat; kosong bila belum pernah disimpan.

  static const _kProduk = 'data_produk';
  static const _kSupplier = 'data_supplier';
  static const _kPesanan = 'data_pesanan';
  static const _kPenjualan = 'data_penjualan';
  static const _kTransaksi = 'data_transaksi';
  static const _kTujuan = 'data_tujuan';

  Future<List<Map<String, dynamic>>> _baca(
    String kunci,
    List<Map<String, dynamic>> Function() contoh,
  ) async {
    await Future<void>.delayed(jeda);
    if (demo) return contoh();
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(kunci);
      if (teks == null) return const [];
      return [
        for (final e in jsonDecode(teks) as List<dynamic>)
          Map<String, dynamic>.from(e as Map),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _tulis(String kunci, List<Map<String, dynamic>> data) async {
    if (demo) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kunci, jsonEncode(data));
    } catch (_) {
      // gagal menyimpan tidak boleh merusak aplikasi
    }
  }

  Future<List<Map<String, dynamic>>> ambilSupplier() =>
      _baca(_kSupplier, () => _supplier);

  Future<List<Map<String, dynamic>>> ambilProduk() =>
      _baca(_kProduk, () => _produk);

  Future<List<Map<String, dynamic>>> ambilPesanan() =>
      _baca(_kPesanan, _pesanan);

  Future<List<Map<String, dynamic>>> ambilPenjualan() =>
      _baca(_kPenjualan, _penjualan);

  Future<List<Map<String, dynamic>>> ambilTransaksi() =>
      _baca(_kTransaksi, _transaksi);

  Future<List<Map<String, dynamic>>> ambilTujuan() =>
      _baca(_kTujuan, _tujuan);

  Future<void> simpanProduk(List<Map<String, dynamic>> d) =>
      _tulis(_kProduk, d);

  Future<void> simpanSupplier(List<Map<String, dynamic>> d) =>
      _tulis(_kSupplier, d);

  Future<void> simpanPesanan(List<Map<String, dynamic>> d) =>
      _tulis(_kPesanan, d);

  Future<void> simpanPenjualan(List<Map<String, dynamic>> d) =>
      _tulis(_kPenjualan, d);

  Future<void> simpanTransaksi(List<Map<String, dynamic>> d) =>
      _tulis(_kTransaksi, d);

  Future<void> simpanTujuan(List<Map<String, dynamic>> d) =>
      _tulis(_kTujuan, d);

  /// Hapus SEMUA data lokal (produk, supplier, pesanan, penjualan,
  /// transaksi, tujuan, dan semua foto). Dipakai saat ganti akun
  /// dengan email berbeda.
  ///
  /// Catatan: `pengaturan_usaha` TIDAK dihapus di sini — itu milik
  /// ProfilRepository dan akan ditimpa lewat `simpan(...)` setelah
  /// pemanggilan ini selesai (lihat `ProfilRepository.mulaiAkunBaru`).
  Future<void> hapusSemuaData() async {
    _cacheFoto.clear();
    if (demo) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait<void>([
        prefs.remove(_kProduk),
        prefs.remove(_kSupplier),
        prefs.remove(_kPesanan),
        prefs.remove(_kPenjualan),
        prefs.remove(_kTransaksi),
        prefs.remove(_kTujuan),
      ]);
      // Hapus semua kunci foto_<id> sekaligus.
      final kunciFoto = prefs
          .getKeys()
          .where((k) => k.startsWith('foto_'))
          .toList(growable: false);
      for (final k in kunciFoto) {
        await prefs.remove(k);
      }
    } catch (_) {
      // gagal menghapus tidak boleh merusak aplikasi
    }
  }

  // BARU ---------------------------------------------------------- foto
  // Disimpan terpisah (kunci foto_<id>) agar data produk tetap ringan.

  final Map<String, Uint8List> _cacheFoto = {};

  /// Langsung ada bila foto sudah pernah dimuat (tanpa menunggu).
  Uint8List? fotoDiCache(String id) => _cacheFoto[id];

  Future<void> simpanFoto(String id, Uint8List bytes) async {
    _cacheFoto[id] = bytes; // sinkron: tampil seketika di layar
    if (demo) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('foto_$id', base64Encode(bytes));
    } catch (_) {
      // gagal menyimpan tidak boleh merusak aplikasi
    }
  }

  Future<Uint8List?> ambilFoto(String id) async {
    final ada = _cacheFoto[id];
    if (ada != null) return ada;
    if (demo) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString('foto_$id');
      if (teks == null) return null;
      final bytes = base64Decode(teks);
      _cacheFoto[id] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  Future<void> hapusFoto(String id) async {
    _cacheFoto.remove(id);
    if (demo) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('foto_$id');
    } catch (_) {}
  }
  // ---------------------------------------------------------------------

  /// Tips & kabar usaha. Sama untuk semua usaha (tidak bergantung data).
  Future<List<Map<String, dynamic>>> ambilInsight() => _tunggu(() => _tips);

  // ------------------------------------------------------ data contoh

  static const List<Map<String, dynamic>> _tips = [
    {
      'id': 'tip_pisah',
      'judul': 'Pisahkan uang usaha dan pribadi',
      'isi': 'Catat uang pribadi sebagai pengeluaran, jangan diambil diam-diam dari kas. Laporan usahamu jadi jujur dan mudah dibaca bank.',
      'jenis': 'tips',
      'tingkat': 'info',
    },
    {
      'id': 'tip_catat',
      'judul': 'Catat setiap hari, walau sedikit',
      'isi': 'Robot butuh minimal 3 hari data penjualan untuk menghitung restok. Makin rutin dicatat, makin akurat usulannya.',
      'jenis': 'tips',
      'tingkat': 'info',
      'aksi': 'catatPenjualan',
    },
    {
      'id': 'tip_rutin',
      'judul': 'Sisihkan dana rutin lebih dulu',
      'isi': 'Buat pos tabungan untuk listrik, sewa, atau cicilan. Dana di pos tidak ikut terhitung sebagai kas belanja.',
      'jenis': 'tips',
      'tingkat': 'info',
      'aksi': 'bukaTabungan',
    },
    {
      'id': 'tip_laris',
      'judul': 'Kenali barang paling laris',
      'isi': 'Pastikan stok barang yang paling sering terjual tidak pernah kosong. Cek usulan restok setiap pagi.',
      'jenis': 'tips',
      'tingkat': 'info',
      'aksi': 'tinjauRestok',
    },
    {
      'id': 'tip_lambat',
      'judul': 'Jangan menumpuk barang yang lambat laku',
      'isi': 'Modal yang mengendap di rak tidak bisa dipakai belanja. Kalau jarang terjual, pesan lebih sedikit atau tolak usulannya.',
      'jenis': 'tips',
      'tingkat': 'info',
    },
    {
      'id': 'tip_supplier',
      'judul': 'Simpan nomor WhatsApp supplier',
      'isi': 'Dengan nomor tersimpan, pesan restok terisi otomatis dan tinggal dikirim.',
      'jenis': 'tips',
      'tingkat': 'info',
    },
  ];

  static const List<Map<String, dynamic>> _supplier = [
    {'id': 's1', 'nama': 'Toko Grosir Makmur', 'wa': '6281200000001'},
    {'id': 's2', 'nama': 'Agen Sembako Jaya', 'wa': '6281200000002'},
    {'id': 's3', 'nama': 'CV Berkah Snack', 'wa': '6281200000003'},
  ];

  static const List<Map<String, dynamic>> _produk = [
    {'id': 'p1', 'nama': 'Minyak Goreng 2L', 'kategori': 'Sembako', 'emoji': '🧴', 'satuan': 'pcs', 'supplierId': 's1', 'hargaBeli': 32000, 'hargaJual': 36000, 'stok': 8, 'rataJualHarian': 3.0, 'leadTime': 2, 'kelipatan': 6},
    {'id': 'p2', 'nama': 'Beras 5kg', 'kategori': 'Sembako', 'emoji': '🌾', 'satuan': 'karung', 'supplierId': 's2', 'hargaBeli': 60000, 'hargaJual': 68000, 'stok': 30, 'rataJualHarian': 2.0, 'leadTime': 3, 'kelipatan': 4},
    {'id': 'p3', 'nama': 'Gula 1kg', 'kategori': 'Sembako', 'emoji': '🍬', 'satuan': 'pcs', 'supplierId': 's1', 'hargaBeli': 14000, 'hargaJual': 16000, 'stok': 5, 'rataJualHarian': 2.0, 'leadTime': 2, 'kelipatan': 10},
    {'id': 'p4', 'nama': 'Mie Instan', 'kategori': 'Sembako', 'emoji': '🍜', 'satuan': 'dus', 'supplierId': 's2', 'hargaBeli': 95000, 'hargaJual': 110000, 'stok': 4, 'rataJualHarian': 1.5, 'leadTime': 2, 'kelipatan': 2},
    {'id': 'p5', 'nama': 'Teh Celup', 'kategori': 'Minuman', 'emoji': '🍵', 'satuan': 'box', 'supplierId': 's1', 'hargaBeli': 9000, 'hargaJual': 11000, 'stok': 20, 'rataJualHarian': 0.5, 'leadTime': 2, 'kelipatan': 12},
    {'id': 'p6', 'nama': 'Kopi Sachet', 'kategori': 'Minuman', 'emoji': '☕', 'satuan': 'renceng', 'supplierId': 's1', 'hargaBeli': 11000, 'hargaJual': 13000, 'stok': 6, 'rataJualHarian': 2.0, 'leadTime': 2, 'kelipatan': 10},
    {'id': 'p7', 'nama': 'Air Mineral', 'kategori': 'Minuman', 'emoji': '💧', 'satuan': 'dus', 'supplierId': 's2', 'hargaBeli': 38000, 'hargaJual': 45000, 'stok': 12, 'rataJualHarian': 1.0, 'leadTime': 2, 'kelipatan': 2},
    {'id': 'p8', 'nama': 'Kerupuk', 'kategori': 'Snack', 'emoji': '🍘', 'satuan': 'bks', 'supplierId': 's3', 'hargaBeli': 8000, 'hargaJual': 10000, 'stok': 9, 'rataJualHarian': 1.0, 'leadTime': 3, 'kelipatan': 5},
    {'id': 'p9', 'nama': 'Biskuit Kelapa', 'kategori': 'Snack', 'emoji': '🍪', 'satuan': 'kaleng', 'supplierId': 's3', 'hargaBeli': 24000, 'hargaJual': 29000, 'stok': 3, 'rataJualHarian': 1.5, 'leadTime': 3, 'kelipatan': 3},
    {'id': 'p10', 'nama': 'Keripik Singkong', 'kategori': 'Snack', 'emoji': '🥔', 'satuan': 'bks', 'supplierId': 's3', 'hargaBeli': 7000, 'hargaJual': 9000, 'stok': 14, 'rataJualHarian': 1.0, 'leadTime': 3, 'kelipatan': 6},
  ];

  DateTime _hari(int n) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).subtract(Duration(days: n));
  }

  /// 14 hari riwayat jual, deterministik (tanpa random) supaya tes stabil.
  List<Map<String, dynamic>> _penjualan() {
    final hasil = <Map<String, dynamic>>[];
    for (var d = 13; d >= 0; d--) {
      for (var i = 0; i < _produk.length; i++) {
        final p = _produk[i];
        final rata = (p['rataJualHarian'] as num).toDouble();
        final variasi = ((d + i) % 3) - 1; // -1, 0, +1
        final qty = (rata + variasi * 0.5).round();
        if (qty <= 0) continue;
        hasil.add({
          'tgl': _hari(d).toIso8601String(),
          'produkId': p['id'],
          'qty': qty,
          'nominal': qty * (p['hargaJual'] as int),
        });
      }
    }
    return hasil;
  }

  /// Transaksi demo selalu SEJALAN dengan penjualan: satu baris per hari.
  List<Map<String, dynamic>> _transaksi() {
    final perHari = <String, int>{};
    for (final s in _penjualan()) {
      final k = s['tgl'] as String;
      perHari[k] = (perHari[k] ?? 0) + (s['nominal'] as int);
    }
    final hasil = <Map<String, dynamic>>[];
    var n = 0;
    perHari.forEach((tgl, total) {
      hasil.add({
        'id': 'td${++n}',
        'tgl': tgl,
        'masuk': true,
        'kategori': 'Penjualan',
        'ket': 'Penjualan harian',
        'nominal': total,
      });
    });
    // Pesanan yang belum tiba => transaksi terencana (belum kurangi saldo).
    for (final o in _pesanan()) {
      final selesai = o['selesai'] as bool;
      hasil.add({
        'id': 't_${o['id']}',
        'tgl': o['tanggal'],
        'masuk': false,
        'kategori': 'Belanja Stok',
        'ket': 'Pesanan ${o['namaProduk']}',
        'nominal': (o['qty'] as int) * (o['hargaSatuan'] as int),
        'direncanakan': !selesai,
      });
    }
    return hasil;
  }

  List<Map<String, dynamic>> _pesanan() {
    String t(int n) => _hari(n).toIso8601String();
    return [
      {'id': 'o1', 'produkId': 'p1', 'namaProduk': 'Minyak Goreng 2L', 'emoji': '🧴', 'supplier': 'Toko Grosir Makmur', 'satuan': 'pcs', 'qty': 12, 'hargaSatuan': 32000, 'tanggal': t(1), 'trxId': 't_o1', 'selesai': false},
      {'id': 'o2', 'produkId': 'p3', 'namaProduk': 'Gula 1kg', 'emoji': '🍬', 'supplier': 'Toko Grosir Makmur', 'satuan': 'pcs', 'qty': 20, 'hargaSatuan': 14000, 'tanggal': t(1), 'trxId': 't_o2', 'selesai': false},
      {'id': 'o3', 'produkId': 'p4', 'namaProduk': 'Mie Instan', 'emoji': '🍜', 'supplier': 'Agen Sembako Jaya', 'satuan': 'dus', 'qty': 4, 'hargaSatuan': 95000, 'tanggal': t(2), 'trxId': 't_o3', 'selesai': false},
      {'id': 'o4', 'produkId': 'p6', 'namaProduk': 'Kopi Sachet', 'emoji': '☕', 'satuan': 'renceng', 'qty': 10, 'hargaSatuan': 11000, 'tanggal': t(2), 'trxId': 't_o4', 'selesai': false},
      {'id': 'o5', 'produkId': 'p9', 'namaProduk': 'Biskuit Kelapa', 'emoji': '🍪', 'satuan': 'kaleng', 'qty': 6, 'hargaSatuan': 24000, 'tanggal': t(3), 'trxId': 't_o5', 'selesai': false},
      {'id': 'o6', 'produkId': 'p2', 'namaProduk': 'Beras 5kg', 'emoji': '🌾', 'supplier': 'Agen Sembako Jaya', 'satuan': 'karung', 'qty': 8, 'hargaSatuan': 60000, 'tanggal': t(6), 'trxId': 't_o6', 'selesai': true},
    ];
  }

  List<Map<String, dynamic>> _tujuan() {
    String t(int n) => _hari(n).toIso8601String();
    return [
      {
        'id': 'g1', 'nama': 'Etalase pendingin', 'emoji': '🧊',
        'jenis': 'Usaha', 'target': 3000000, 'mulai': t(20),
        'setoran': [
          {'ket': 'Sisihan awal', 'nominal': 300000, 'tgl': t(10)},
        ],
      },
      {
        'id': 'g2', 'nama': 'Listrik & air', 'emoji': '💡',
        'jenis': 'Usaha', 'target': 600000, 'mulai': t(25), 'tenggat': t(-5),
        'setoran': [
          {'ket': 'Setoran 1', 'nominal': 200000, 'tgl': t(18)},
          {'ket': 'Setoran 2', 'nominal': 150000, 'tgl': t(9)},
        ],
      },
      {
        'id': 'g3', 'nama': 'Sewa tempat', 'emoji': '🏪',
        'jenis': 'Usaha', 'target': 2500000, 'mulai': t(30), 'tenggat': t(-21),
        'setoran': [
          {'ket': 'Setoran bulan ini', 'nominal': 1200000, 'tgl': t(7)},
        ],
      },
      {
        'id': 'g4', 'nama': 'Dana darurat', 'emoji': '🛡️',
        'jenis': 'Usaha', 'target': 5000000, 'mulai': t(40),
        'setoran': [
          {'ket': 'Setoran awal', 'nominal': 800000, 'tgl': t(15)},
        ],
      },
      {
        'id': 'g5', 'nama': 'Umrah', 'emoji': '🕋',
        'jenis': 'Pribadi', 'target': 25000000, 'mulai': t(60),
        'tenggat': t(-300),
        'setoran': [
          {'ket': 'Setoran awal', 'nominal': 2000000, 'tgl': t(30)},
        ],
      },
      {
        'id': 'g6', 'nama': 'Pendidikan anak', 'emoji': '🎓',
        'jenis': 'Pribadi', 'target': 10000000, 'mulai': t(50),
        'tenggat': t(-120),
        'setoran': [
          {'ket': 'Setoran awal', 'nominal': 500000, 'tgl': t(20)},
        ],
      },
    ];
  }
}