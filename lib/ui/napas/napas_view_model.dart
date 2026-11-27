import 'package:flutter/foundation.dart';

import '../../data/repositories/napas_repository.dart';
import '../../domain/format_rupiah.dart';
import '../../domain/napas_usaha.dart';

/// ViewModel layar Napas Usaha: hasil hitungan, simulasi restok, dan kalimat.
class NapasViewModel extends ChangeNotifier {
  NapasViewModel({required this.napas}) {
    for (final s in napas.sumber) {
      s.addListener(_dariRepository);
    }
  }

  final NapasRepository napas;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  bool _simulasi = false;
  HasilNapas? _dasar;
  HasilNapas? _skenario;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await napas.muat();
    } catch (_) {
      error = 'Data kas tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  bool get bolehLihat => napas.bolehLihat;

  bool get simulasi => _simulasi;
  void setSimulasi(bool v) {
    if (v == _simulasi) return;
    _simulasi = v;
    notifyListeners();
  }

  int get jumlahUsulan => napas.jumlahUsulan;
  int get totalUsulan => napas.totalUsulan;
  bool get adaUsulan => jumlahUsulan > 0;

  /// Ramalan dengan pesanan yang sudah berjalan saja.
  HasilNapas get dasar => _dasar ??= napas.hitung();

  /// Ramalan bila semua usulan robot disetujui.
  HasilNapas get skenario => _skenario ??= napas.hitung(denganUsulan: true);

  /// Yang ditampilkan di angka utama.
  HasilNapas get aktif => (_simulasi && adaUsulan) ? skenario : dasar;

  String get kesimpulan {
    final n = aktif;
    switch (n.status) {
      case StatusNapas.belumCukupData:
        return 'Catat transaksi minimal $minHariData hari berbeda supaya '
            'DAGIRA bisa meramal.';
      case StatusNapas.kritis:
        final h = n.hariHabis;
        return h == null
            ? 'Kas diperkirakan tidak cukup. Tahan belanja yang belum mendesak.'
            : 'Kas diperkirakan habis dalam $h hari. Tahan belanja yang belum '
                'mendesak atau tambah pemasukan.';
      case StatusNapas.waspada:
        final b = n.hariBawahBatas;
        if (b == null) {
          return 'Kas hanya cukup menutup pengeluaran rutin kurang dari 7 '
              'hari. Awasi belanja berikutnya.';
        }
        return b == 0
            ? 'Kas sudah di bawah batas aman. Awasi belanja berikutnya.'
            : 'Kas diperkirakan turun di bawah batas aman dalam $b hari.';
      case StatusNapas.aman:
        return 'Kas aman sampai $horizonHari hari ke depan berdasarkan '
            'kebiasaan $jendelaHari hari terakhir.';
    }
  }

  /// Kalimat hasil simulasi. Kosong bila belum ada usulan atau data kurang.
  String get kesimpulanSimulasi {
    final n = skenario;
    if (!adaUsulan || !n.dataCukup) return '';
    final habis = n.hariHabis;
    if (habis != null) {
      return 'Kalau semua usulan disetujui, kas diperkirakan minus mulai hari '
          'ke-$habis. Kurangi jumlah atau pilih yang paling mendesak.';
    }
    return 'Kalau semua usulan disetujui (${formatRupiah(totalUsulan)}), kas '
        'terendah ${formatRupiah(n.saldoMin ?? n.saldo)} pada hari '
        'ke-${n.hariSaldoMin ?? 0}.';
  }

  void _dariRepository() {
    _dasar = null;
    _skenario = null;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in napas.sumber) {
      s.removeListener(_dariRepository);
    }
    super.dispose();
  }
}