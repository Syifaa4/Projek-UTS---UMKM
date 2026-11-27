import 'tanggal.dart';

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus',
  'September', 'Oktober', 'November', 'Desember',
];

/// "Jumat, 20 November 2026"
String tanggalLengkap(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// "14.05"
String jamMenit(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

/// "Hari ini", "Kemarin", atau "18 November 2026".
String labelHari(DateTime d) {
  if (hariSama(d, hariIni())) return 'Hari ini';
  if (hariSama(d, hariLalu(1))) return 'Kemarin';
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
}
