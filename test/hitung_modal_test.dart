import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/domain/hitung_modal.dart';

void main() {
  test('contoh dokumen: 52.500 untuk 8 potong = Rp6.563 per potong', () {
    final h = hitungModal(
      komponen: const [
        KomponenModal(nama: 'Ayam 1 kg', biaya: 38000),
        KomponenModal(nama: 'Bumbu', biaya: 6000),
        KomponenModal(nama: 'Minyak', biaya: 4500),
        KomponenModal(nama: 'Biaya tambahan', biaya: 4000),
      ],
      jumlahJadi: 8,
    );
    expect(h.modalTotal, 52500);
    expect(h.modalPerUnit, 6563);
    expect(h.lengkap, isTrue);
  });

  test('beli lalu jual: barang ditambah ongkir dibagi jumlah beli', () {
    final h = hitungModal(
      komponen: const [
        KomponenModal(nama: 'Barang', biaya: 120000),
        KomponenModal(nama: 'Ongkir', biaya: 10000),
      ],
      jumlahJadi: 10,
    );
    expect(h.modalPerUnit, 13000);
  });

  test('komponen tanpa harga ditandai dan tidak ikut dijumlah', () {
    final h = hitungModal(
      komponen: const [
        KomponenModal(nama: 'Ayam', biaya: 38000),
        KomponenModal(nama: 'Bumbu'),
      ],
      jumlahJadi: 4,
    );
    expect(h.tanpaHarga, ['Bumbu']);
    expect(h.modalTotal, 38000);
    expect(h.lengkap, isFalse);
  });

  test('baris kosong diabaikan, biaya tanpa nama tetap dihitung', () {
    final h = hitungModal(
      komponen: const [
        KomponenModal(nama: ''),
        KomponenModal(nama: '  '),
        KomponenModal(nama: '', biaya: 5000),
      ],
      jumlahJadi: 1,
    );
    expect(h.jumlahKomponen, 1);
    expect(h.modalTotal, 5000);
    expect(h.lengkap, isTrue);
  });

  test('jumlah jadi 0 tidak membagi nol dan belum lengkap', () {
    final h = hitungModal(
      komponen: const [KomponenModal(nama: 'Bahan', biaya: 10000)],
      jumlahJadi: 0,
    );
    expect(h.modalPerUnit, 0);
    expect(h.lengkap, isFalse);
  });

  test('biaya negatif dianggap nol', () {
    final h = hitungModal(
      komponen: const [
        KomponenModal(nama: 'Bahan', biaya: 10000),
        KomponenModal(nama: 'Salah ketik', biaya: -5000),
      ],
      jumlahJadi: 1,
    );
    expect(h.modalTotal, 10000);
  });

  test('saran harga jual dibulatkan ke atas', () {
    expect(saranHargaJual(6563, 30), 9000); // 8.531,9 -> kelipatan 500
    expect(saranHargaJual(6563, 20), 8000); // 7.875,6 -> kelipatan 500
    expect(saranHargaJual(1000, 30), 1300); // pas, kelipatan 100
    expect(saranHargaJual(1250, 30), 1700); // 1.625 -> kelipatan 100
    expect(saranHargaJual(0, 30), 0);
  });

  test('untung dalam persen dari modal', () {
    expect(markupPersen(6563, 9000)!, closeTo(37.1, 0.1));
    expect(markupPersen(0, 9000), isNull);
  });
}