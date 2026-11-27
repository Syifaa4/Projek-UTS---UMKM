import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umkm_copilot/data/repositories/keuangan_repository.dart';
import 'package:umkm_copilot/data/repositories/profil_repository.dart';
import 'package:umkm_copilot/data/repositories/tabungan_repository.dart';
import 'package:umkm_copilot/data/services/dagira_service.dart';
import 'package:umkm_copilot/domain/models/penjualan.dart';
import 'package:umkm_copilot/domain/models/transaksi.dart';

void main() {
  late ProfilRepository profil;
  late KeuanganRepository keuangan;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final service = DagiraService(jeda: Duration.zero);
    profil = ProfilRepository(service);
    await profil.muat();
    keuangan = KeuanganRepository(service, profil, TabunganRepository(service));
    await keuangan.muat();
  });

  Penjualan jual(int qty, int nominal) => Penjualan(
      tgl: DateTime.now(), produkId: 'p1', qty: qty, nominal: nominal);

  test('usaha baru: saldo 0, riwayat kosong', () {
    expect(keuangan.saldo, 0);
    expect(keuangan.riwayatTransaksi, isEmpty);
  });

  test('saldo = kas awal dari setup + uang masuk - uang keluar', () async {
    await profil.selesaiSetup(
      namaUsaha: 'Toko',
      jenisUsaha: 'Jasa',
      namaPemilik: 'Ani',
      saldoAwal: 1000000,
      batasAman: 0,
      pin: '1234',
    );
    expect(keuangan.saldo, 1000000);
    keuangan.catatPenjualan([jual(2, 36000)]);
    keuangan.catatPengeluaran(10000, 'Transportasi', '');
    expect(keuangan.saldo, 1026000);
  });

  test('penjualan menghasilkan struk dengan rincian yang tersimpan', () {
    final trx = keuangan.catatPenjualan(
      [jual(2, 36000)],
      rincian: const [
        RincianTransaksi(
            nama: 'Minyak goreng', qty: 2, harga: 18000, satuan: 'liter'),
      ],
    );
    expect(trx, isNotNull);
    expect(trx!.nominal, 36000);
    expect(trx.kategori, 'Penjualan');
    expect(trx.rincian.single.nama, 'Minyak goreng');
    expect(keuangan.riwayatTransaksi.first.id, trx.id);
  });

  test('penjualan kosong tidak mencatat apa pun', () {
    expect(keuangan.catatPenjualan([]), isNull);
    expect(keuangan.riwayatTransaksi, isEmpty);
  });

  test('pengeluaran dan omzet mengembalikan struk tersimpan', () {
    final k = keuangan.catatPengeluaran(25000, 'Transportasi', 'Bensin');
    expect(k.masuk, false);
    expect(k.ket, 'Bensin');
    final o = keuangan.catatOmzet(500000);
    expect(o.masuk, true);
    expect(o.kategori, 'Omzet harian');
    expect(keuangan.riwayatTransaksi.length, 2);
    expect(keuangan.saldo, 475000);
  });

  test('transaksi terencana tidak muncul di riwayat dan tidak ubah saldo', () {
    keuangan.tambahTransaksi(keuangan.buatTransaksi(
        masuk: false,
        kategori: 'Belanja Stok',
        ket: 'Pesanan',
        nominal: 100000,
        direncanakan: true));
    expect(keuangan.riwayatTransaksi, isEmpty);
    expect(keuangan.saldo, 0);
  });
}
