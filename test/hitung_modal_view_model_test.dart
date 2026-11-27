import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/domain/hitung_modal.dart';
import 'package:umkm_copilot/ui/hitung_modal/hitung_modal_view_model.dart';

void main() {
  late HitungModalViewModel vm;

  setUp(() => vm = HitungModalViewModel());
  tearDown(() => vm.dispose());

  void isi(int i, String nama, int? biaya) {
    final id = vm.baris[i].id;
    vm.ubahNama(id, nama);
    vm.ubahBiaya(id, biaya);
  }

  test('load selesai tanpa error', () async {
    await vm.load();
    expect(vm.isLoading, isFalse);
    expect(vm.error, isNull);
  });

  test('awal: baris kosong, belum bisa dipakai', () {
    expect(vm.baris.length, 3);
    expect(vm.bisaPakai, isFalse);
    expect(vm.alasanBelumBisa, 'Isi minimal satu biaya.');
  });

  test('contoh ayam: modal, saran harga, dan hasil pakai', () {
    vm.tambahBaris();
    isi(0, 'Ayam 1 kg', 38000);
    isi(1, 'Bumbu', 6000);
    isi(2, 'Minyak', 4500);
    isi(3, 'Biaya tambahan', 4000);
    vm.setJumlah(8);

    expect(vm.hasil.modalTotal, 52500);
    expect(vm.hasil.modalPerUnit, 6563);
    expect(vm.saranHarga, 9000);
    expect(vm.untungSaran, 2437);
    expect(vm.bisaPakai, isTrue);
    expect(vm.alasanBelumBisa, isNull);
    expect(vm.hasilPakai.modal, 6563);
    expect(vm.hasilPakai.hargaJual, 9000);
  });

  test('komponen tanpa harga menghalangi tombol pakai', () {
    isi(0, 'Ayam', 38000);
    isi(1, 'Bumbu', null);
    vm.setJumlah(4);
    expect(vm.tanpaHarga(vm.baris[1]), isTrue);
    expect(vm.bisaPakai, isFalse);
    expect(vm.alasanBelumBisa, contains('Bumbu'));

    isi(1, 'Bumbu', 6000);
    expect(vm.bisaPakai, isTrue);
  });

  test('tanpa harga jual saran: hargaJual null', () {
    isi(0, 'Bahan', 10000);
    vm.setJumlah(2);
    vm.setPakaiHargaJual(false);
    expect(vm.hasilPakai.modal, 5000);
    expect(vm.hasilPakai.hargaJual, isNull);
  });

  test('ganti persen untung mengubah saran harga', () {
    isi(0, 'Bahan', 10000);
    vm.setJumlah(1);
    final tiga = vm.saranHarga;
    vm.setMarkup(50);
    expect(vm.saranHarga, greaterThan(tiga));
  });

  test('ganti jenis: kosong dimuat ulang, yang berisi dipertahankan', () {
    vm.pilihJenis(JenisModal.paket);
    expect(vm.jenis, JenisModal.paket);
    expect(vm.petunjuk(0), 'Isi paket 1');

    isi(0, 'Kopi', 8000);
    vm.pilihJenis(JenisModal.karya);
    expect(vm.jenis, JenisModal.karya);
    expect(vm.baris[0].nama, 'Kopi');
    expect(vm.baris[0].biaya, 8000);
  });

  test('baris terakhir tidak bisa dihapus', () {
    while (vm.baris.length > 1) {
      vm.hapusBaris(vm.baris.last.id);
    }
    vm.hapusBaris(vm.baris.first.id);
    expect(vm.baris.length, 1);
  });

  test('ViewModel memberi tahu layar saat isian berubah', () {
    var n = 0;
    vm.addListener(() => n++);
    isi(0, 'Bahan', 1000);
    expect(n, greaterThan(0));
  });
}