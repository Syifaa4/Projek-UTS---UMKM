/// Siapa boleh apa. Satu tempat, supaya layar tidak menebak sendiri.
///
/// STAF   : mencatat penjualan, menerima barang (centang), melihat stok.
/// PEMILIK: semua milik staf + uang (saldo, untung, tabungan, laporan),
///          harga beli, setujui/tolak restok, supplier, pengaturan, PIN.
class Izin {
  const Izin({required this.pemilik});
  final bool pemilik;

  bool get catatPenjualan => true;
  bool get terimaBarang => true;
  bool get lihatStok => true;

  bool get lihatSaldoDanUntung => pemilik;
  bool get lihatHargaBeli => pemilik;
  bool get catatPengeluaran => pemilik;
  bool get putuskanRestok => pemilik;
  bool get kelolaProduk => pemilik;
  bool get kelolaSupplier => pemilik;
  bool get kelolaTabungan => pemilik;
  bool get lihatLaporan => pemilik;
  bool get ubahPengaturan => pemilik;
}