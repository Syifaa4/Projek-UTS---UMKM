import 'package:flutter/foundation.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../domain/models/pesanan_restok.dart';
import '../../domain/models/produk.dart';
import '../../domain/models/rekomendasi.dart';
import '../../domain/models/supplier.dart';
import '../../domain/pesan_wa.dart';

/// Satu usulan restok lengkap dengan produk dan suppliernya, siap tampil.
class UsulanItem {
  const UsulanItem({
    required this.rekom,
    required this.produk,
    required this.supplier,
  });

  final Rekomendasi rekom;
  final Produk produk;
  final Supplier? supplier;

  int get kelipatan => produk.kelipatan < 1 ? 1 : produk.kelipatan;
  bool get bisaKurangi => rekom.qty > kelipatan;
}

/// Satu supplier beserta jumlah produk yang memakainya.
class SupplierItem {
  const SupplierItem({required this.supplier, required this.dipakai});

  final Supplier supplier;
  final int dipakai;
}

/// ViewModel halaman Restok: usulan robot, badge, dan supplier.
class RestokViewModel extends ChangeNotifier {
  RestokViewModel({
    required this.restok,
    required this.produk,
    required this.supplier,
    required this.keuangan,
    required this.pesanan,
    required this.profil,
  }) {
    for (final s in _sumber) {
      s.addListener(_dariRepository);
    }
  }

  final RestokRepository restok;
  final ProdukRepository produk;
  final SupplierRepository supplier;
  final KeuanganRepository keuangan;
  final PesananRepository pesanan;
  final ProfilRepository profil;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  List<Listenable> get _sumber =>
      [restok, produk, supplier, keuangan, pesanan, profil];

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait<void>([
        produk.muat(),
        supplier.muat(),
        keuangan.muat(),
        pesanan.muat(),
      ]);
    } catch (_) {
      error = 'Data restok tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------ izin
  bool get bolehPutuskan => profil.izin.putuskanRestok;
  bool get bolehKelolaSupplier => profil.izin.kelolaSupplier;

  // ------------------------------------------------------ badge & kas
  int get jumlahUsulan => restok.menunggu.length;
  int get jumlahPesanan => pesanan.jumlahBelumSelesai;

  /// Boleh negatif; tampilan yang membulatkan ke nol.
  int get kasTersedia => keuangan.kasTersedia;

  // ----------------------------------------------------------- usulan
  List<UsulanItem> get usulan => [
        for (final r in restok.menunggu)
          if (produk.cari(r.produkId) case final p?)
            UsulanItem(
                rekom: r, produk: p, supplier: supplier.cari(p.supplierId)),
      ];

  List<Rekomendasi> get ditolak => restok.daftar(StatusRekomendasi.ditolak);

  String namaProduk(String produkId) => produk.cari(produkId)?.nama ?? '-';

  /// Menjalankan robot lagi. Mengembalikan jumlah usulan baru.
  int hitungUlang() => restok.jalankanRobot();

  void tambah(UsulanItem u) =>
      restok.ubahQty(u.rekom.id, u.rekom.qty + u.kelipatan);

  void kurangi(UsulanItem u) {
    if (!u.bisaKurangi) return;
    restok.ubahQty(u.rekom.id, u.rekom.qty - u.kelipatan);
  }

  /// Mengembalikan pesanan yang dibuat, atau null bila gagal.
  PesananRestok? setujui(UsulanItem u) => restok.setujui(u.rekom.id);

  void tolak(UsulanItem u, String alasan) =>
      restok.tolak(u.rekom.id, alasan);

  void pulihkan(Rekomendasi r) => restok.pulihkan(r.id);

  // --------------------------------------------------------- supplier
  List<SupplierItem> get daftarSupplier {
    final aktif = produk.aktif;
    return [
      for (final s in supplier.semua)
        SupplierItem(
          supplier: s,
          dipakai: aktif.where((p) => p.supplierId == s.id).length,
        ),
    ];
  }

  void tambahSupplier({required String nama, required String wa}) =>
      supplier.tambah(Supplier(id: supplier.idBaru(), nama: nama, wa: wa));

  void ubahSupplier(Supplier lama,
          {required String nama, required String wa}) =>
      supplier.perbarui(lama.copyWith(nama: nama, wa: wa));

  /// Pesan penolakan bila supplier masih dipakai produk; null bila boleh.
  String? alasanTidakBisaHapus(SupplierItem s) => s.dipakai > 0
      ? '${s.supplier.nama} masih dipakai ${s.dipakai} produk. '
          'Ganti supplier produknya dulu.'
      : null;

  void hapusSupplier(Supplier s) => supplier.hapus(s.id);

  bool punyaWa(Supplier s) => s.wa.isNotEmpty;

  /// Sapaan awal untuk chat WhatsApp ke supplier ini.
  String pesanSapa(Supplier s) => pesanSapaSupplier(
        namaUsaha: profil.pengaturan.namaUsaha,
        namaSupplier: s.nama,
      );

  // -------------------------------------------------------- lifecycle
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