import 'package:flutter/foundation.dart';

import '../../domain/models/supplier.dart';
import '../services/dagira_service.dart';

class SupplierRepository extends ChangeNotifier {
  SupplierRepository(this._service);

  final DagiraService _service;
  List<Supplier> _daftar = const [];
  Future<void>? _pemuatan;
  int _seq = 100;

  List<Supplier> get semua => List.unmodifiable(_daftar);

  Supplier? cari(String id) {
    for (final s in _daftar) {
      if (s.id == id) return s;
    }
    return null;
  }

  String idBaru() => 's${++_seq}';

  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    try {
      final data = await _service.ambilSupplier();
      _daftar = data.map(Supplier.fromJson).toList();
      notifyListeners();
    } catch (_) {
      _pemuatan = null;
      rethrow;
    }
  }

  void tambah(Supplier s) {
    _daftar = [..._daftar, s];
    notifyListeners();
  }

  void perbarui(Supplier s) {
    _daftar = [for (final x in _daftar) x.id == s.id ? s : x];
    notifyListeners();
  }

  void hapus(String id) {
    _daftar = _daftar.where((s) => s.id != id).toList();
    notifyListeners();
  }
}
