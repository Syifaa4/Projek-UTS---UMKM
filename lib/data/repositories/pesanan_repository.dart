import 'package:flutter/foundation.dart';

import '../../domain/models/pesanan_restok.dart';
import '../services/dagira_service.dart';

/// REPOSITORY data aksi. Wajib ChangeNotifier: saat item dicentang,
/// Beranda dan badge tab Restok ikut berubah.
class PesananRepository extends ChangeNotifier {
  PesananRepository(this._service);

  final DagiraService _service;
  List<PesananRestok> _daftar = const [];
  Future<void>? _pemuatan;
  int _seq = 100;

  List<PesananRestok> get semua => List.unmodifiable(_daftar);
  List<PesananRestok> get belumSelesai =>
      _daftar.where((p) => !p.selesai).toList();
  List<PesananRestok> get selesai => _daftar.where((p) => p.selesai).toList();
  int get jumlahBelumSelesai => _daftar.where((p) => !p.selesai).length;

  String idBaru() => 'o${++_seq}';

  PesananRestok? cari(String id) {
    for (final p in _daftar) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    try {
      final data = await _service.ambilPesanan();
      _daftar = data.map(PesananRestok.fromJson).toList();
      notifyListeners();
    } catch (_) {
      _pemuatan = null;
      rethrow;
    }
  }

  void tambah(PesananRestok p) {
    _daftar = [p, ..._daftar];
    notifyListeners();
  }

  /// Menandai bahwa WhatsApp ke supplier sudah dibuka untuk pesanan ini.
  void tandaiWaDibuka(String id) {
    final i = _daftar.indexWhere((p) => p.id == id);
    if (i < 0 || _daftar[i].waDibuka) return;
    _daftar = [..._daftar]..[i] = _daftar[i].copyWith(waDibuka: true);
    notifyListeners();
  }

  /// Mengubah status centang. Mengembalikan pesanan yang sudah diperbarui,
  /// atau null bila tidak ada perubahan.
  PesananRestok? setSelesai(String id, bool nilai) {
    final i = _daftar.indexWhere((p) => p.id == id);
    if (i < 0) return null;
    final lama = _daftar[i];
    if (lama.selesai == nilai) return null;
    final baru = lama.copyWith(selesai: nilai);
    _daftar = [..._daftar]..[i] = baru;
    notifyListeners();
    return baru;
  }
}
