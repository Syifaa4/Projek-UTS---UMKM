import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../data/repositories/insight_repository.dart';
import '../data/repositories/keuangan_repository.dart';
import '../data/repositories/laporan_repository.dart';
import '../data/repositories/napas_repository.dart';
import '../data/repositories/pesanan_repository.dart';
import '../data/repositories/produk_repository.dart';
import '../data/repositories/profil_repository.dart';
import '../data/repositories/restok_repository.dart';
import '../data/repositories/riwayat_repository.dart';
import '../data/repositories/supplier_repository.dart';
import '../data/repositories/tabungan_repository.dart';
import '../data/services/dagira_service.dart';

/// Default: usaha BARU yang kosong (tanpa produk/transaksi contoh).
/// Untuk melihat data contoh (presentasi/tes):
///   flutter run --dart-define=DEMO=true
const bool _demo = bool.fromEnvironment('DEMO', defaultValue: false);

/// Tempat satu-satunya Service dan Repository didaftarkan.
/// Urutan penting: yang dipakai repository lain harus didaftarkan lebih dulu.
class AppDependencies extends StatefulWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  /// Membuang semua repository lalu membuatnya ulang dari penyimpanan.
  static void mulaiUlang(BuildContext context) =>
      context.findAncestorStateOfType<_AppDependenciesState>()?._ulang();

  @override
  State<AppDependencies> createState() => _AppDependenciesState();
}

class _AppDependenciesState extends State<AppDependencies> {
  int _generasi = 0;

  void _ulang() => setState(() => _generasi++);

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey(_generasi),
      child: MultiProvider(
        providers: [
          Provider<DagiraService>(
            create: (_) => DagiraService(demo: _demo),
          ),
          ChangeNotifierProvider<ProfilRepository>(
            create: (c) => ProfilRepository(c.read<DagiraService>()),
          ),
          ChangeNotifierProvider<TabunganRepository>(
            create: (c) => TabunganRepository(c.read<DagiraService>()),
          ),
          ChangeNotifierProvider<SupplierRepository>(
            create: (c) => SupplierRepository(c.read<DagiraService>()),
          ),
          ChangeNotifierProvider<ProdukRepository>(
            create: (c) => ProdukRepository(c.read<DagiraService>()),
          ),
          ChangeNotifierProvider<PesananRepository>(
            create: (c) => PesananRepository(c.read<DagiraService>()),
          ),
          ChangeNotifierProvider<KeuanganRepository>(
            create: (c) => KeuanganRepository(
              c.read<DagiraService>(),
              c.read<ProfilRepository>(),
              c.read<TabunganRepository>(),
            ),
          ),
          ChangeNotifierProvider<RiwayatRepository>(
            create: (_) => RiwayatRepository(),
          ),
          ChangeNotifierProvider<RestokRepository>(
            create: (c) => RestokRepository(
              produk: c.read<ProdukRepository>(),
              supplier: c.read<SupplierRepository>(),
              keuangan: c.read<KeuanganRepository>(),
              pesanan: c.read<PesananRepository>(),
              profil: c.read<ProfilRepository>(),
              riwayat: c.read<RiwayatRepository>(),
            ),
          ),
          Provider<NapasRepository>(
            create: (c) => NapasRepository(
              keuangan: c.read<KeuanganRepository>(),
              profil: c.read<ProfilRepository>(),
              pesanan: c.read<PesananRepository>(),
              produk: c.read<ProdukRepository>(),
              restok: c.read<RestokRepository>(),
            ),
          ),
          ChangeNotifierProvider<InsightRepository>(
            create: (c) => InsightRepository(
              service: c.read<DagiraService>(),
              profil: c.read<ProfilRepository>(),
              produk: c.read<ProdukRepository>(),
              keuangan: c.read<KeuanganRepository>(),
              restok: c.read<RestokRepository>(),
              pesanan: c.read<PesananRepository>(),
              tabungan: c.read<TabunganRepository>(),
              napas: c.read<NapasRepository>(),
            ),
          ),
          Provider<LaporanRepository>(
            create: (c) => LaporanRepository(
              keuangan: c.read<KeuanganRepository>(),
              produk: c.read<ProdukRepository>(),
              restok: c.read<RestokRepository>(),
            ),
          ),
        ],
        child: widget.child,
      ),
    );
  }
}

/// Memuat semua data awal sekali (aman dipanggil ulang saat "Coba lagi").
/// Profil dimuat lebih dulu karena PIN/peran bergantung padanya, lalu
/// robot dijalankan sekali supaya rekomendasi siap saat Beranda tampil.
Future<void> siapkanData(BuildContext context) async {
  final profil = context.read<ProfilRepository>();
  final supplier = context.read<SupplierRepository>();
  final tabungan = context.read<TabunganRepository>();
  final produk = context.read<ProdukRepository>();
  final pesanan = context.read<PesananRepository>();
  final keuangan = context.read<KeuanganRepository>();
  final restok = context.read<RestokRepository>();

  await profil.muat();
  await Future.wait<void>([
    supplier.muat(),
    tabungan.muat(),
    produk.muat(),
    pesanan.muat(),
    keuangan.muat(),
  ]);
  restok.jalankanRobot();
}