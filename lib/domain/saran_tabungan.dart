import 'models/tujuan.dart';

/// Saran berapa yang perlu disisihkan agar target tercapai tepat waktu.
class SaranSisih {
  const SaranSisih(this.nominal, {required this.perMinggu});
  final int nominal;

  /// true = per minggu, false = per hari.
  final bool perMinggu;
}

DateTime _hari(DateTime d) => DateTime(d.year, d.month, d.day);

/// Sisa hari menuju tenggat (negatif = sudah lewat), null bila tanpa tenggat.
int? sisaHariTenggat(Tujuan t, {DateTime? sekarang}) {
  final tenggat = t.tenggat;
  if (tenggat == null) return null;
  return _hari(tenggat).difference(_hari(sekarang ?? DateTime.now())).inDays;
}

/// Null jika tanpa tenggat, target sudah tercapai, atau tenggat sudah lewat.
SaranSisih? saranSisih(Tujuan t, {DateTime? sekarang}) {
  final hari = sisaHariTenggat(t, sekarang: sekarang);
  if (hari == null || hari <= 0) return null;
  final kurang = t.target - t.terkumpul;
  if (kurang <= 0) return null;
  // Pembulatan ke atas dengan bilangan bulat (hindari galat desimal).
  if (hari >= 14) {
    return SaranSisih((kurang * 7 + hari - 1) ~/ hari, perMinggu: true);
  }
  return SaranSisih((kurang + hari - 1) ~/ hari, perMinggu: false);
}
