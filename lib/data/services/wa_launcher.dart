import 'package:url_launcher/url_launcher.dart';

import '../../domain/pesan_wa.dart';

/// Membuka WhatsApp ke [nomor] dengan [pesan] terisi.
/// Mengembalikan false bila gagal dibuka (mis. WhatsApp tidak terpasang).
Future<bool> bukaWa(String nomor, String pesan) async {
  try {
    return await launchUrl(
      Uri.parse(tautanWa(nomor, pesan)),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
