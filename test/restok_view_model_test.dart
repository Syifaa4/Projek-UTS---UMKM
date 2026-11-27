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
import 'package:umkm_copilot/ui/restok/restok_view_model.dart';

void main() {
  late ProfilRepository profil;
  late ProdukRepository produk;
  late RestokRepository restok;
  late RestokViewModel vm;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final service = DagiraService(jeda: Duration.zero);
    profil = ProfilRepository(service);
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
    final supplier = SupplierRepository(service);
    final keuangan =
        KeuanganRepository(service, profil, TabunganRepository(service));
    final pesanan = PesananRepository(service);
    restok = RestokRepository(
      produk: produk,
      supplier: supplier,
      keuangan: keuangan,
      pesanan: pesanan,
      profil: profil,
      riwayat: RiwayatRepository(),
    );
    produk.tambah(const Produk(
      id: 'p1',
      nama: 'Kopi susu',
      kategori: 'Minuman',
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
    vm = RestokViewModel(
      restok: restok,
      produk: produk,
      supplier: supplier,
      keuangan: keuangan,
      pesanan: pesanan,
      profil: profil,
    );
  });

  tearDown(() => vm.dispose());

  test('load selesai tanpa error', () async {
    await vm.load();
    expect(vm.isLoading, isFalse);
    expect(vm.error, isNull);
  });

  test('robot menghasilkan usulan lengkap dengan produknya', () {
    expect(vm.usulan, isEmpty);
    expect(vm.hitungUlang(), 1);
    expect(vm.jumlahUsulan, 1);
    expect(vm.usulan.single.produk.id, 'p1');
    expect(vm.usulan.single.supplier, isNull);
  });

  test('tambah dan kurangi jumlah memakai kelipatan, tidak di bawah batas', () {
    vm.hitungUlang();
    final awal = vm.usulan.single.rekom.qty;

    vm.tambah(vm.usulan.single);
    expect(vm.usulan.single.rekom.qty, awal + 1);
    vm.kurangi(vm.usulan.single);
    expect(vm.usulan.single.rekom.qty, awal);

    restok.ubahQty(vm.usulan.single.rekom.id, 1);
    expect(vm.usulan.single.bisaKurangi, isFalse);
    vm.kurangi(vm.usulan.single);
    expect(vm.usulan.single.rekom.qty, 1);
  });

  test('setujui membuat pesanan: usulan berkurang, badge pesanan bertambah', () {
    vm.hitungUlang();
    final o = vm.setujui(vm.usulan.single);
    expect(o, isNotNull);
    expect(vm.jumlahUsulan, 0);
    expect(vm.jumlahPesanan, 1);
  });

  test('tolak menahan usulan, pulihkan mengembalikannya', () {
    vm.hitungUlang();
    vm.tolak(vm.usulan.single, 'Stok masih cukup');
    expect(vm.usulan, isEmpty);
    expect(vm.ditolak.single.alasan, 'Stok masih cukup');
    expect(vm.namaProduk('p1'), 'Kopi susu');

    vm.pulihkan(vm.ditolak.single);
    expect(vm.usulan.length, 1);
  });

  test('staf tidak boleh memutuskan restok atau mengelola supplier', () {
    expect(vm.bolehPutuskan, isTrue);
    expect(vm.bolehKelolaSupplier, isTrue);
    expect(profil.jadiStaf(), isTrue);
    expect(vm.bolehPutuskan, isFalse);
    expect(vm.bolehKelolaSupplier, isFalse);
  });

  test('supplier: tambah, ubah, hapus, dan dicegah bila masih dipakai', () {
    vm.tambahSupplier(nama: 'Toko Maju', wa: '6281234567890');
    vm.tambahSupplier(nama: 'Toko Kosong', wa: '');
    expect(vm.daftarSupplier.length, 2);

    final maju = vm.daftarSupplier.first.supplier;
    vm.ubahSupplier(maju, nama: 'Toko Maju Jaya', wa: maju.wa);
    expect(vm.daftarSupplier.first.supplier.nama, 'Toko Maju Jaya');

    produk.tambah(Produk(
      id: 'p2',
      nama: 'Teh',
      kategori: 'Minuman',
      satuan: 'box',
      supplierId: maju.id,
      hargaBeli: 9000,
      hargaJual: 11000,
      stok: 5,
      rataJualHarian: 0,
      leadTime: 2,
      kelipatan: 1,
    ));
    final dipakai = vm.daftarSupplier.first;
    expect(dipakai.dipakai, 1);
    expect(vm.alasanTidakBisaHapus(dipakai), contains('1 produk'));

    final kosong = vm.daftarSupplier.last;
    expect(vm.alasanTidakBisaHapus(kosong), isNull);
    vm.hapusSupplier(kosong.supplier);
    expect(vm.daftarSupplier.length, 1);
  });

  test('ViewModel memberi tahu layar saat data berubah', () {
    var n = 0;
    vm.addListener(() => n++);
    vm.hitungUlang();
    expect(n, greaterThan(0));
  });

  // ---- BARU: Test dari Langkah 9 ----
  test('chat supplier: nomor kosong terdeteksi dan sapaan memakai nama usaha', () {
    vm.tambahSupplier(nama: 'Toko Maju', wa: '6281234567890');
    vm.tambahSupplier(nama: 'Toko Kosong', wa: '');
    final maju = vm.daftarSupplier.first.supplier;
    final kosong = vm.daftarSupplier.last.supplier;
    expect(vm.punyaWa(maju), isTrue);
    expect(vm.punyaWa(kosong), isFalse);
    expect(vm.pesanSapa(maju), 'Halo Kak Toko Maju, saya dari Kopi Senja.');
  });
}