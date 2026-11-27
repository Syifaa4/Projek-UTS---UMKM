import 'package:flutter/foundation.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/tabungan_repository.dart';
import '../../domain/models/tujuan.dart';

/// ViewModel halaman Tabungan: daftar pos, total, dan filter jenis.
class TabunganViewModel extends ChangeNotifier {
  TabunganViewModel({
    required this.tabungan,
    required this.keuangan,
    required this.profil,
  }) {
    for (final s in _sumber) {
      s.addListener(_dariRepository);
    }
  }

  final TabunganRepository tabungan;
  final KeuanganRepository keuangan;
  final ProfilRepository profil;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  String? _filter; // null = semua
  String? get filter => _filter;

  List<Listenable> get _sumber => [tabungan, keuangan, profil];

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait<void>([tabungan.muat(), keuangan.muat()]);
    } catch (_) {
      error = 'Data tabungan tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Hanya pemilik yang boleh melihat tabungan.
  bool get bolehLihat => profil.izin.kelolaTabungan;

  void pilihFilter(String? jenis) {
    if (_filter == jenis) return;
    _filter = jenis;
    notifyListeners();
  }

  List<Tujuan> get daftar => tabungan.byJenis(_filter);
  int get totalTerkumpul => tabungan.totalTerkumpul;
  int get totalTarget => tabungan.totalTarget;

  double get persen => totalTarget == 0
      ? 0.0
      : (totalTerkumpul / totalTarget).clamp(0.0, 1.0).toDouble();

  /// Saldo yang belum terkunci di pos mana pun.
  int get bisaDialokasikan => keuangan.bisaDialokasikan;

  void _dariRepository() => notifyListeners();

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _sumber) {
      s.removeListener(_dariRepository);
    }
    super.dispose();
  }
}