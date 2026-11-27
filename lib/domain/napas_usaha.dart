import 'models/transaksi.dart';
import 'tanggal.dart';

/// Kebiasaan dihitung dari 14 hari terakhir.
const int jendelaHari = 14;

/// Minimal hari berbeda yang punya transaksi sebelum boleh meramal.
const int minHariData = 3;

/// Berapa hari ke depan diramal.
const int horizonHari = 14;

/// Transaksi pembelian stok. Dihitung terpisah dari pengeluaran rutin.
const String kategoriBelanjaStok = 'Belanja Stok';

enum StatusNapas { belumCukupData, kritis, waspada, aman }

/// Belanja yang akan membayar pada hari ke-[hari] (1 = besok).
class BelanjaTerjadwal {
  const BelanjaTerjadwal({
    required this.hari,
    required this.nominal,
    this.ket = '',
  });

  final int hari;
  final int nominal;
  final String ket;
}

class TitikKas {
  const TitikKas(this.hari, this.saldo);

  final int hari;
  final int saldo;
}

class HasilNapas {
  const HasilNapas({
    required this.status,
    required this.dataCukup,
    required this.hariData,
    required this.saldo,
    required this.batasAman,
    this.rataMasuk = 0,
    this.rataKeluar = 0,
    this.napasHari,
    this.ramalan = const [],
    this.totalBelanja = 0,
    this.saldoMin,
    this.hariSaldoMin,
    this.hariHabis,
    this.hariBawahBatas,
  });

  final StatusNapas status;
  final bool dataCukup;

  /// Jumlah hari berbeda yang punya transaksi di jendela 14 hari.
  final int hariData;
  final int saldo;
  final int batasAman;

  /// Rata-rata per hari (di luar belanja stok untuk uang keluar).
  final double rataMasuk;
  final double rataKeluar;

  /// Berapa hari kas menutup pengeluaran rutin tanpa penjualan.
  /// null = belum ada pengeluaran rutin tercatat.
  final double? napasHari;

  /// Saldo hari ke-0 sampai [horizonHari].
  final List<TitikKas> ramalan;
  final int totalBelanja;

  /// Saldo terendah dalam ramalan dan hari terjadinya.
  final int? saldoMin;
  final int? hariSaldoMin;

  /// Hari pertama saldo di bawah nol; null = tidak minus.
  final int? hariHabis;

  /// Hari pertama saldo di bawah batas aman; null = tidak tembus.
  final int? hariBawahBatas;

  double get netHarian => rataMasuk - rataKeluar;
}

DateTime _awal(DateTime d) => DateTime(d.year, d.month, d.day);

int _selisihHari(DateTime a, DateTime b) =>
    DateTime.utc(a.year, a.month, a.day)
        .difference(DateTime.utc(b.year, b.month, b.day))
        .inDays;

/// Menghitung napas usaha dan ramalan kas.
///
/// [belanja] = belanja stok yang akan dibayar (pesanan berjalan, dan
/// usulan bila sedang disimulasikan). [hari] hanya untuk pengujian.
HasilNapas hitungNapas({
  required List<Transaksi> transaksi,
  required int saldo,
  required int batasAman,
  List<BelanjaTerjadwal> belanja = const [],
  DateTime? hari,
}) {
  final sekarang = _awal(hari ?? hariIni());
  final mulai = sekarang.subtract(const Duration(days: jendelaHari - 1));
  final besok = sekarang.add(const Duration(days: 1));
  final totalBelanja = belanja.fold<int>(0, (a, b) => a + b.nominal);

  final terpakai = <Transaksi>[
    for (final t in transaksi)
      if (!t.direncanakan && !t.tgl.isBefore(mulai) && t.tgl.isBefore(besok))
        t,
  ];
  final hariAda = {for (final t in terpakai) _awal(t.tgl)};

  if (hariAda.length < minHariData) {
    return HasilNapas(
      status: StatusNapas.belumCukupData,
      dataCukup: false,
      hariData: hariAda.length,
      saldo: saldo,
      batasAman: batasAman,
      totalBelanja: totalBelanja,
    );
  }

  final pertama = hariAda.reduce((a, b) => a.isBefore(b) ? a : b);
  final rentang = _selisihHari(sekarang, pertama) + 1;

  var masuk = 0, keluar = 0;
  for (final t in terpakai) {
    if (t.masuk) {
      masuk += t.nominal;
    } else if (t.kategori != kategoriBelanjaStok) {
      keluar += t.nominal;
    }
  }
  final rataMasuk = masuk / rentang;
  final rataKeluar = keluar / rentang;
  final net = rataMasuk - rataKeluar;

  // Napas: kas setelah belanja terjadwal dibayar, dibagi pengeluaran rutin.
  final dana = saldo - totalBelanja;
  double? napas;
  if (rataKeluar > 0) napas = dana <= 0 ? 0 : dana / rataKeluar;

  // Ramalan harian.
  final titik = <TitikKas>[];
  int? hariHabis, hariBawah, hariMin;
  var saldoMin = saldo;
  for (var h = 0; h <= horizonHari; h++) {
    final terbayar = belanja
        .where((b) => b.hari <= h)
        .fold<int>(0, (a, b) => a + b.nominal);
    final s = (saldo + net * h).round() - terbayar;
    titik.add(TitikKas(h, s));
    if (hariMin == null || s < saldoMin) {
      saldoMin = s;
      hariMin = h;
    }
    if (s < 0) hariHabis ??= h;
    if (s < batasAman) hariBawah ??= h;
  }

  final StatusNapas status;
  if (saldoMin < 0) {
    status = StatusNapas.kritis;
  } else if (saldoMin < batasAman || (napas != null && napas < 7)) {
    status = StatusNapas.waspada;
  } else {
    status = StatusNapas.aman;
  }

  return HasilNapas(
    status: status,
    dataCukup: true,
    hariData: hariAda.length,
    saldo: saldo,
    batasAman: batasAman,
    rataMasuk: rataMasuk,
    rataKeluar: rataKeluar,
    napasHari: napas,
    ramalan: titik,
    totalBelanja: totalBelanja,
    saldoMin: saldoMin,
    hariSaldoMin: hariMin,
    hariHabis: hariHabis,
    hariBawahBatas: hariBawah,
  );
}