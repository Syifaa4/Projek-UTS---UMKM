import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/data/repositories/produk_repository.dart';
import 'package:umkm_copilot/data/services/dagira_service.dart';
import 'package:umkm_copilot/domain/models/produk.dart';

Produk _p(String id, String nama, {String kategori = 'Makanan'}) => Produk(
      id: id,
      nama: nama,
      kategori: kategori,
      emoji: '🍜',
      satuan: 'porsi',
      supplierId: '',
      hargaBeli: 5000,
      hargaJual: 10000,
      stok: 10,
      rataJualHarian: 0,
      leadTime: 2,
      kelipatan: 1,
    );

void main() {
  late ProdukRepository repo;

  setUp(() async {
    repo = ProdukRepository(DagiraService(jeda: Duration.zero));
    await repo.muat();
  });

  test('usaha baru: tidak ada produk', () {
    expect(repo.semua, isEmpty);
    expect(repo.kategori, isEmpty);
  });

  test('tambah, kategori bebas, dan ID unik', () {
    final a = repo.idBaru();
    repo.tambah(_p(a, 'Nasi goreng'));
    repo.tambah(_p('x2', 'Tas rajut', kategori: 'Kerajinan'));
    expect(repo.semua.length, 2);
    expect(repo.kategori, ['Makanan', 'Kerajinan']);
    expect(repo.cari(a)?.nama, 'Nasi goreng');
  });

  test('perbarui mengganti produk yang sama', () {
    repo.tambah(_p('a', 'Kopi'));
    repo.perbarui(repo.cari('a')!.copyWith(hargaJual: 15000, stok: 3));
    expect(repo.cari('a')!.hargaJual, 15000);
    expect(repo.cari('a')!.stok, 3);
    expect(repo.semua.length, 1);
  });

  test('arsipkan menyembunyikan tapi tidak menghapus', () {
    repo.tambah(_p('a', 'Kopi'));
    repo.arsipkan('a');
    expect(repo.aktif, isEmpty);
    expect(repo.semua.length, 1);
    expect(repo.kategori, isEmpty);
  });

  test('cek nama kembar: abaikan huruf besar, produk sendiri, dan arsip', () {
    repo.tambah(_p('a', 'Kopi Susu'));
    expect(repo.namaSudahAda('kopi susu'), true);
    expect(repo.namaSudahAda('  KOPI SUSU '), true);
    expect(repo.namaSudahAda('Kopi Susu', kecuali: 'a'), false);
    repo.arsipkan('a');
    expect(repo.namaSudahAda('Kopi Susu'), false);
  });
}
