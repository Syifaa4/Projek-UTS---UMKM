/// Satu baris riwayat aktivitas (apa yang dilakukan pemilik/robot).
class LogAktivitas {
  const LogAktivitas({
    required this.tgl,
    required this.aksi,
    required this.hasil,
  });

  final DateTime tgl;
  final String aksi;
  final String hasil;
}
