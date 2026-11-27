import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/domain/pesan_wa.dart';

void main() {
  test('tautan wa.me: nomor dan pesan di-encode dengan benar', () {
    final url = tautanWa('6281234567890', 'Halo Kak, pesan 2 kg & 3 pcs');
    expect(url, startsWith('https://wa.me/6281234567890?text='));
    final teks = Uri.parse(url).queryParameters['text'];
    expect(teks, 'Halo Kak, pesan 2 kg & 3 pcs');
    expect(url, isNot(contains(' ')));
  });

  test('pesan restok memuat usaha, supplier, dan semua barang', () {
    final pesan = pesanRestok(
      namaUsaha: 'Kopi Senja',
      namaSupplier: 'Pak Budi',
      item: const [
        ItemPesan(nama: 'Biji kopi', qty: 5, satuan: 'kg'),
        ItemPesan(nama: 'Gelas', qty: 100, satuan: 'pcs'),
      ],
    );
    expect(pesan, contains('Halo Kak Pak Budi'));
    expect(pesan, contains('Kopi Senja'));
    expect(pesan, contains('- Biji kopi 5 kg'));
    expect(pesan, contains('- Gelas 100 pcs'));
    expect(pesan, contains('estimasi pengiriman'));
  });

  test('tanpa nama supplier, sapaan tetap sopan', () {
    final pesan = pesanRestok(
      namaUsaha: 'Toko',
      namaSupplier: '  ',
      item: const [ItemPesan(nama: 'Gula', qty: 1, satuan: 'kg')],
    );
    expect(pesan, startsWith('Halo, saya dari Toko'));
  });

  test('sapaan supplier memuat nama supplier dan usaha', () {
    expect(
      pesanSapaSupplier(namaUsaha: 'Kopi Senja', namaSupplier: 'Pak Budi'),
      'Halo Kak Pak Budi, saya dari Kopi Senja.',
    );
    expect(pesanSapaSupplier(namaUsaha: '', namaSupplier: ''), 'Halo.');
  });
}