import 'package:flutter/foundation.dart';

import '../../domain/models/log_aktivitas.dart';
import '../../domain/tanggal.dart';

/// REPOSITORY riwayat aktivitas: jejak apa yang dilakukan pemilik dan robot.
class RiwayatRepository extends ChangeNotifier {
  final List<LogAktivitas> _log = [];

  List<LogAktivitas> get semua => List.unmodifiable(_log);

  /// [unik] true = lewati jika catatan yang sama sudah ada hari ini.
  void catat(String aksi, String hasil, {bool unik = false}) {
    if (unik &&
        _log.take(15).any((e) =>
            e.aksi == aksi &&
            e.hasil == hasil &&
            hariSama(e.tgl, DateTime.now()))) {
      return;
    }
    _log.insert(
        0, LogAktivitas(tgl: DateTime.now(), aksi: aksi, hasil: hasil));
    if (_log.length > 150) _log.removeLast();
    notifyListeners();
  }
}
