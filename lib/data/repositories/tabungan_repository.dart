import 'package:flutter/foundation.dart';

import '../../domain/models/tujuan.dart';
import '../services/dagira_service.dart';

class TabunganRepository extends ChangeNotifier {
  TabunganRepository(this._service);

  final DagiraService _service;
  List<Tujuan> _daftar = const [];
  Future<void>? _pemuatan;
  int _seq = 100;

  List<Tujuan> get semua => List.unmodifiable(_daftar);
  int get totalTerkumpul => _daftar.fold<int>(0, (a, t) => a + t.terkumpul);
  int get totalTarget => _daftar.fold<int>(0, (a, t) => a + t.target);

  List<Tujuan> byJenis(String? jenis) =>
      jenis == null ? semua : _daftar.where((t) => t.jenis == jenis).toList();

  String idBaru() => 'g${++_seq}';

  Tujuan? cari(String id) {
    for (final t in _daftar) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    try {
      final data = await _service.ambilTujuan();
      _daftar = data.map(Tujuan.fromJson).toList();
      notifyListeners();
    } catch (_) {
      _pemuatan = null;
      rethrow;
    }
  }

  void tambah(Tujuan t) {
    _daftar = [..._daftar, t];
    notifyListeners();
  }

  void perbarui(Tujuan t) {
    _daftar = [for (final x in _daftar) x.id == t.id ? t : x];
    notifyListeners();
  }

  void hapus(String id) {
    _daftar = _daftar.where((t) => t.id != id).toList();
    notifyListeners();
  }

  void tambahSetoran(String tujuanId, Setoran s) {
    final t = cari(tujuanId);
    if (t == null) return;
    perbarui(t.copyWith(setoran: [...t.setoran, s]));
  }

  void hapusSetoran(String tujuanId, Setoran s) {
    final t = cari(tujuanId);
    if (t == null) return;
    perbarui(t.copyWith(setoran: t.setoran.where((x) => x != s).toList()));
  }
}
