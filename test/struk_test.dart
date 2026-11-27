import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/domain/format_tanggal.dart';
import 'package:umkm_copilot/domain/models/transaksi.dart';
import 'package:umkm_copilot/domain/struk.dart';

void main() {
  final tgl = DateTime(2026, 11, 20, 14, 5);

  test('format tanggal dan jam bahasa Indonesia', () {
    expect(tanggalLengkap(tgl), 'Jumat, 20 November 2026');
    expect(jamMenit(tgl), '14.05');
    expect(jamMenit(DateTime(2026, 1, 1, 9, 5)), '09.05');
    expect(labelHari(DateTime.now()), 'Hari ini');
    expect(labelHari(DateTime.now().subtract(const Duration(days: 1))),
        'Kemarin');
  });

  test('judul struk menurut jenis transaksi', () {
    Transaksi t(bool masuk, String kat) => Transaksi(
        id: 'x', tgl: tgl, masuk: masuk, kategori: kat, ket: '', nominal: 1);
    expect(judulStruk(t(true, 'Penjualan')), 'STRUK PENJUALAN');
    expect(judulStruk(t(true, 'Omzet harian')), 'CATATAN UANG MASUK');
    expect(judulStruk(t(false, 'Listrik & Air')), 'BUKTI PENGELUARAN');
  });

  test('teks struk penjualan memuat rincian, tanggal, dan total', () {
    final trx = Transaksi(
      id: 't101',
      tgl: tgl,
      masuk: true,
      kategori: 'Penjualan',
      ket: '3 barang',
      nominal: 51000,
      rincian: const [
        RincianTransaksi(
            nama: 'Minyak goreng', qty: 2, harga: 18000, satuan: 'liter'),
        RincianTransaksi(nama: 'Gula', qty: 1, harga: 15000, satuan: 'kg'),
      ],
    );
    final teks = teksStruk(trx, 'Toko Berkah');
    expect(teks, contains('Toko Berkah'));
    expect(teks, contains('STRUK PENJUALAN'));
    expect(teks, contains('Jumat, 20 November 2026 · 14.05'));
    expect(teks, contains('No. t101'));
    expect(teks, contains('Minyak goreng'));
    expect(teks, contains('2 liter x Rp 18.000 = Rp 36.000'));
    expect(teks, contains('TOTAL Rp 51.000'));
  });

  test('struk draft (belum tersimpan) tidak menampilkan nomor', () {
    final draft = Transaksi(
        id: '',
        tgl: tgl,
        masuk: false,
        kategori: 'Transportasi',
        ket: 'Bensin',
        nominal: 25000);
    final teks = teksStruk(draft, 'Toko');
    expect(teks, isNot(contains('No.')));
    expect(teks, contains('Transportasi: Bensin'));
    expect(teks, contains('TOTAL Rp 25.000'));
  });

  test('rincian lama tidak berubah walau dibaca dari JSON', () {
    final r = RincianTransaksi.fromJson(
        const RincianTransaksi(nama: 'Kaos', qty: 3, harga: 50000, satuan: 'pcs')
            .toJson());
    expect(r.subtotal, 150000);
    expect(r.satuan, 'pcs');
  });
}
