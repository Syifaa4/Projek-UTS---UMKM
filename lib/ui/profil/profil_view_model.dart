import 'package:flutter/foundation.dart';

import '../../data/repositories/profil_repository.dart';
import '../../domain/models/pengaturan_usaha.dart';
import '../core/theme/theme_controller.dart';

/// ViewModel halaman Profil: info usaha, peran, tampilan, dan keluar.
class ProfilViewModel extends ChangeNotifier {
  ProfilViewModel({required this.profil, required this.tema}) {
    profil.addListener(_dariRepository);
    tema.addListener(_dariRepository);
  }

  final ProfilRepository profil;
  final ThemeController tema;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await profil.muat();
    } catch (_) {
      error = 'Profil tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------ data
  PengaturanUsaha get pengaturan => profil.pengaturan;
  bool get pemilik => profil.modePemilik;
  bool get punyaPin => profil.punyaPin;

  String get inisial {
    final nama = pengaturan.namaUsaha;
    return nama.isEmpty ? 'D' : nama[0].toUpperCase();
  }

  String get labelPeran =>
      '${pengaturan.namaPemilik} · ${pemilik ? 'Pemilik' : 'Staf'}';

  // ------------------------------------------------------------ peran
  /// Pindah ke mode staf. Mengembalikan pesan, atau null bila ditolak
  /// (belum ada PIN, jadi tidak akan bisa kembali jadi pemilik).
  String? jadiStaf() => profil.jadiStaf()
      ? 'Mode staf aktif. Saldo dan keputusan restok disembunyikan.'
      : null;

  /// Masuk mode pemilik. Mengembalikan pesan hasil untuk SnackBar.
  String masukPemilik(String pin) =>
      profil.masukPemilik(pin) ? 'Mode pemilik aktif.' : profil.pesanPinGagal;

  // ----------------------------------------------------------- tampilan
  bool get gelap => tema.isDark;
  bool get teksBesar => tema.besar;
  Future<void> setGelap(bool v) => tema.setGelap(v);
  Future<void> setBesar(bool v) => tema.setBesar(v);

  Future<void> keluar() => profil.keluar();

  void _dariRepository() => notifyListeners();

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    profil.removeListener(_dariRepository);
    tema.removeListener(_dariRepository);
    super.dispose();
  }
}