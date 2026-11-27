import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umkm_copilot/data/repositories/keuangan_repository.dart';
import 'package:umkm_copilot/data/repositories/pesanan_repository.dart';
import 'package:umkm_copilot/data/repositories/produk_repository.dart';
import 'package:umkm_copilot/data/repositories/profil_repository.dart';
import 'package:umkm_copilot/data/repositories/restok_repository.dart';
import 'package:umkm_copilot/data/repositories/riwayat_repository.dart';
import 'package:umkm_copilot/data/repositories/supplier_repository.dart';
import 'package:umkm_copilot/data/repositories/tabungan_repository.dart';
import 'package:umkm_copilot/data/services/dagira_service.dart';
import 'package:umkm_copilot/ui/checklist/checklist_view_model.dart';

void main() {
  late ProdukRepository produk;
  late PesananRepository pesanan;
  late KeuanganRepository keuangan;
  late ChecklistViewModel vm;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final service = DagiraService(demo: true, jeda: Duration.zero);
    final profil = ProfilRepository(service);
    final tabungan = TabunganRepository(service);
    final supplier = SupplierRepository(service);
    produk = ProdukRepository(service);
    keuangan = KeuanganRepository(service, profil, tabungan);
    pesanan = PesananRepository(service);
    final riwayat = RiwayatRepository();
    final restok = RestokRepository(
      produk: produk,
      supplier: supplier,
      keuangan: keuangan,
      pesanan: pesanan,
      profil: profil,
      riwayat: riwayat,
    );
    await Future.wait<void>([
      profil.muat(),
      supplier.muat(),
      tabungan.muat(),
    ]);
    vm = ChecklistViewModel(
      pesanan: pesanan,
      produk: produk,
      keuangan: keuangan,
      restok: restok,
      riwayat: riwayat,
    );
    await vm.load();
  });

  tearDown(() => vm.dispose());

  test('load selesai: tidak loading dan tidak error', () {
    expect(vm.isLoading, false);
    expect(vm.error, isNull);
    expect(vm.belumSelesai, isNotEmpty);
  });

  test('mencentang pesanan: pindah ke Selesai, stok dan saldo berubah', () {
    final o1 = vm.belumSelesai.firstWhere((p) => p.id == 'o1');
    final stokAwal = produk.cari('p1')!.stok;
    final saldoAwal = keuangan.saldo;
    final belumAwal = pesanan.jumlahBelumSelesai;

    vm.toggle(o1, true);

    expect(vm.selesai.any((p) => p.id == 'o1'), isTrue);
    expect(vm.belumSelesai.any((p) => p.id == 'o1'), isFalse);
    expect(produk.cari('p1')!.stok, stokAwal + o1.qty);
    expect(pesanan.jumlahBelumSelesai, belumAwal - 1);
    // transaksi terencana jadi nyata: saldo berkurang sebesar total pesanan
    expect(keuangan.saldo, saldoAwal - o1.total);
  });

  test('membatalkan centang mengembalikan stok dan saldo', () {
    final o1 = vm.belumSelesai.firstWhere((p) => p.id == 'o1');
    final stokAwal = produk.cari('p1')!.stok;
    final saldoAwal = keuangan.saldo;

    vm.toggle(o1, true);
    final dicentang = vm.selesai.firstWhere((p) => p.id == 'o1');
    vm.toggle(dicentang, false);

    expect(produk.cari('p1')!.stok, stokAwal);
    expect(keuangan.saldo, saldoAwal);
    expect(vm.belumSelesai.any((p) => p.id == 'o1'), isTrue);
  });
}
