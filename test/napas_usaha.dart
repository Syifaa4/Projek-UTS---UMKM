import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/domain/models/transaksi.dart';
import 'package:umkm_copilot/domain/napas_usaha.dart';
import 'package:umkm_copilot/domain/tanggal.dart';

var _n = 0;

Transaksi trx(
  int lalu,
  bool masuk,
  int nominal, {
  String kategori = 'Penjualan',
  bool rencana = false,
}) =>
    Transaksi(
      id: 't${_n++}',
      tgl: hariLalu(lalu),
      masuk: masuk,
      kategori: kategori,
      ket: '-',
      nominal: nominal,
      direncanakan: rencana,
    );

/// Setiap hari dari 0 sampai [hari]-1: masuk dan keluar tetap.
List<Transaksi> harian(int hari, {required int masuk, required int keluar}) => [
      for (var i = 0; i < hari; i++) ...[
        if (masuk > 0) trx(i, true, masuk),
        if (keluar > 0) trx(i, false, keluar, kategori: 'Listrik'),
      ],
    ];

void main() {
  test('data kurang dari 3 hari tidak diramal', () {
    final h = hitungNapas(
        transaksi: harian(2, masuk: 100000, keluar: 50000),
        saldo: 1000000,
        batasAman: 0);
    expect(h.status, StatusNapas.belumCukupData);
    expect(h.dataCukup, isFalse);
    expect(h.hariData, 2);
    expect(h.ramalan, isEmpty);
  });

  test('rata-rata, napas, dan ramalan dihitung dari 5 hari data', () {
    final h = hitungNapas(
        transaksi: harian(5, masuk: 200000, keluar: 50000),
        saldo: 1000000,
        batasAman: 0);
    expect(h.dataCukup, isTrue);
    expect(h.rataMasuk, 200000);
    expect(h.rataKeluar, 50000);
    expect(h.netHarian, 150000);
    expect(h.napasHari, 20);
    expect(h.ramalan.length, horizonHari + 1);
    expect(h.ramalan.last.saldo, 1000000 + 150000 * horizonHari);
    expect(h.status, StatusNapas.aman);
    expect(h.hariHabis, isNull);
  });

  test('belanja stok tidak dihitung sebagai pengeluaran rutin', () {
    final data = [
      ...harian(5, masuk: 200000, keluar: 50000),
      trx(1, false, 300000, kategori: kategoriBelanjaStok),
    ];
    final h = hitungNapas(transaksi: data, saldo: 1000000, batasAman: 0);
    expect(h.rataKeluar, 50000);
    expect(h.napasHari, 20);
  });

  test('transaksi terencana dan yang lebih lama dari 14 hari diabaikan', () {
    final data = [
      ...harian(3, masuk: 100000, keluar: 0),
      trx(0, true, 9000000, rencana: true),
      trx(20, true, 9000000),
    ];
    final h = hitungNapas(transaksi: data, saldo: 500000, batasAman: 0);
    expect(h.hariData, 3);
    expect(h.rataMasuk, 100000);
  });

  test('arus bersih negatif: kas diperkirakan minus dan status kritis', () {
    final h = hitungNapas(
        transaksi: harian(4, masuk: 20000, keluar: 120000),
        saldo: 250000,
        batasAman: 0);
    expect(h.netHarian, -100000);
    expect(h.ramalan[2].saldo, 50000);
    expect(h.hariHabis, 3);
    expect(h.status, StatusNapas.kritis);
  });

  test('belanja terjadwal menurunkan kas pada harinya dan menembus batas aman',
      () {
    final h = hitungNapas(
      transaksi: harian(4, masuk: 100000, keluar: 100000),
      saldo: 500000,
      batasAman: 200000,
      belanja: const [BelanjaTerjadwal(hari: 2, nominal: 400000)],
    );
    expect(h.ramalan[1].saldo, 500000);
    expect(h.ramalan[2].saldo, 100000);
    expect(h.hariBawahBatas, 2);
    expect(h.saldoMin, 100000);
    expect(h.hariSaldoMin, 2);
    expect(h.hariHabis, isNull);
    expect(h.status, StatusNapas.waspada);
  });

  test('belanja lebih besar dari saldo membuat kas minus', () {
    final h = hitungNapas(
      transaksi: harian(4, masuk: 100000, keluar: 100000),
      saldo: 300000,
      batasAman: 0,
      belanja: const [BelanjaTerjadwal(hari: 1, nominal: 500000)],
    );
    expect(h.hariHabis, 1);
    expect(h.status, StatusNapas.kritis);
    expect(h.totalBelanja, 500000);
  });

  test('tanpa pengeluaran rutin: napas tidak terhingga (null) dan aman', () {
    final h = hitungNapas(
        transaksi: harian(4, masuk: 100000, keluar: 0),
        saldo: 100000,
        batasAman: 0);
    expect(h.napasHari, isNull);
    expect(h.status, StatusNapas.aman);
  });

  test('napas kurang dari 7 hari berstatus waspada walau ramalan tidak minus',
      () {
    final h = hitungNapas(
        transaksi: harian(4, masuk: 300000, keluar: 100000),
        saldo: 400000,
        batasAman: 0);
    expect(h.napasHari, 4);
    expect(h.hariHabis, isNull);
    expect(h.status, StatusNapas.waspada);
  });
}