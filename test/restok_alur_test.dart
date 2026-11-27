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
import 'package:umkm_copilot/domain/models/penjualan.dart';
import 'package:umkm_copilot/domain/models/produk.dart';
import 'package:umkm_copilot/domain/tanggal.dart';

void main() {
  late ProdukRepository produk;
  late KeuanganRepository keuangan;
  late PesananRepository pesanan;
  late RestokRepository restok;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final service = DagiraService(jeda: Duration.zero);
    final profil = ProfilRepository(service);
    await profil.muat();
    await profil.selesaiSetup(
      namaUsaha: 'Kopi Senja',
      jenisUsaha: 'Minuman',
      namaPemilik: 'Budi',
      saldoAwal: 10000000,
      batasAman: 0,
      pin: '1234',
    );
    produk = ProdukRepository(service);
    keuangan = KeuanganRepository(service, profil, TabunganRepository(service));
    pesanan = PesananRepository(service);
    restok = RestokRepository(
      produk: produk,
      supplier: SupplierRepository(service),
      keuangan: keuangan,
      pesanan: pesanan,
      profil: profil,
      riwayat: RiwayatRepository(),
    );

    // Produk BARU tanpa supplier, stok tinggal 3, laku 7 per hari selama 5 hari.
    produk.tambah(const Produk(
      id: 'p1',
      nama: 'Kopi susu',
      kategori: 'Minuman',
      emoji: '☕',
      satuan: 'gelas',
      supplierId: '',
      hargaBeli: 5000,
      hargaJual: 12000,
      stok: 3,
      rataJualHarian: 0,
      leadTime: 2,
      kelipatan: 1,
    ));
    keuangan.catatPenjualan([
      for (var i = 0; i < 5; i++)
        Penjualan(tgl: hariLalu(i), produkId: 'p1', qty: 7, nominal: 84000),
    ]);
  });

  test('robot tetap membuat usulan walau supplier belum diisi', () {
    final baru = restok.jalankanRobot();
    expect(baru, 1);
    expect(restok.menunggu.single.produkId, 'p1');
  });

  test('usulan tidak ganda saat robot dijalankan lagi', () {
    restok.jalankanRobot();
    expect(restok.jalankanRobot(), 0);
    expect(restok.menunggu.length, 1);
  });

  test('ubah jumlah usulan; nilai di bawah 1 diabaikan', () {
    restok.jalankanRobot();
    final id = restok.menunggu.single.id;
    restok.ubahQty(id, 20);
    expect(restok.menunggu.single.qty, 20);
    restok.ubahQty(id, 0);
    expect(restok.menunggu.single.qty, 20);
  });

  test('setujui: pesanan dibuat, kas tersedia turun, saldo belum berubah', () {
    restok.jalankanRobot();
    final r = restok.menunggu.single;
    final saldo = keuangan.saldo;
    final kas = keuangan.kasTersedia;

    final o = restok.setujui(r.id);

    expect(o, isNotNull);
    expect(restok.menunggu, isEmpty);
    expect(pesanan.belumSelesai.single.id, o!.id);
    expect(o.waDibuka, false);
    expect(keuangan.saldo, saldo);
    expect(keuangan.kasTersedia, kas - o.total);
  });

  test('tolak menahan usulan, pulihkan mengembalikannya', () {
    restok.jalankanRobot();
    final id = restok.menunggu.single.id;
    restok.tolak(id, 'Stok masih cukup');
    expect(restok.menunggu, isEmpty);
    expect(restok.jalankanRobot(), 0); // ditahan beberapa hari

    restok.pulihkan(id);
    expect(restok.menunggu.single.id, id);
  });

  test('tandai WhatsApp dibuka hanya mengubah pesanan itu', () {
    restok.jalankanRobot();
    final o = restok.setujui(restok.menunggu.single.id)!;
    pesanan.tandaiWaDibuka(o.id);
    expect(pesanan.cari(o.id)!.waDibuka, true);
    expect(pesanan.cari(o.id)!.selesai, false);
  });
}
