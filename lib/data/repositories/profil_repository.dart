
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/izin.dart';
import '../../domain/models/pengaturan_usaha.dart';
import '../services/dagira_service.dart';

/// REPOSITORY profil usaha, aturan robot, dan peran (pemilik/staf).
///
/// Aturan keamanan:
/// - PIN disimpan sebagai hash + garam (bukan teks polos).
/// - Setelah PIN dibuat, masuk mode pemilik SELALU butuh PIN yang benar.
/// - Aplikasi dibuka dalam mode staf bila PIN sudah ada (terkunci).
/// - 5x salah PIN => terkunci 30 detik.
class ProfilRepository extends ChangeNotifier {
  ProfilRepository(this._service);

  static const _kunci = 'pengaturan_usaha';
  static const _maksGagal = 5;
  static const _lamaKunci = Duration(seconds: 30);

  final DagiraService _service;
  PengaturanUsaha _p = const PengaturanUsaha();
  bool _modePemilik = true;
  Future<void>? _pemuatan;

  int _gagal = 0;
  DateTime? _terkunciHingga;

  PengaturanUsaha get pengaturan => _p;
  bool get modePemilik => _modePemilik;
  bool get punyaPin => _p.punyaPin;
  Izin get izin => Izin(pemilik: _modePemilik);

  /// Sisa detik terkunci (0 = tidak terkunci).
  int get sisaKunciDetik {
    final t = _terkunciHingga;
    if (t == null) return 0;
    final s = t.difference(DateTime.now()).inSeconds + 1;
    return s > 0 ? s : 0;
  }

  /// Pesan untuk SnackBar setelah [masukPemilik] gagal.
  String get pesanPinGagal => sisaKunciDetik > 0
      ? 'Terlalu banyak salah. Coba lagi $sisaKunciDetik detik lagi.'
      : 'PIN salah.';

  Future<void> muat({bool paksa = false}) {
    if (paksa) _pemuatan = null;
    return _pemuatan ??= _ambil();
  }

  Future<void> _ambil() async {
    final awal = PengaturanUsaha.fromJson(await _service.ambilProfilAwal());
    try {
      final prefs = await SharedPreferences.getInstance();
      final teks = prefs.getString(_kunci);
      _p = teks == null
          ? awal
          : PengaturanUsaha.fromJson(jsonDecode(teks) as Map<String, dynamic>);
    } catch (_) {
      _p = awal;
    }
    // PIN sudah ada => mulai terkunci (staf). Belum ada => belum ada
    // yang perlu dilindungi (onboarding akan mewajibkan membuat PIN).
    _modePemilik = !_p.punyaPin;
    notifyListeners();
  }

  Future<void> simpan(PengaturanUsaha baru) async {
    _p = baru;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kunci, jsonEncode(baru.toJson()));
    } catch (_) {
      // gagal menyimpan permanen tidak boleh merusak aplikasi
    }
  }

  // ------------------------------------------------- Alur awal (Langkah 1)

  /// Layar perkenalan sudah dilihat.
  Future<void> selesaiIntro() => simpan(_p.copyWith(sudahIntro: true));

  /// Masuk akun contoh (belum tersambung server). [email] boleh kosong
  /// untuk "lanjut tanpa akun".
  Future<void> masuk(String email) =>
      simpan(_p.copyWith(sudahMasuk: true, emailAkun: email.trim()));

  /// Keluar akun: kembali ke layar masuk. Data usaha tidak dihapus.
  Future<void> keluar() => simpan(_p.copyWith(sudahMasuk: false));

  /// true bila [email] berbeda dari akun yang datanya tersimpan di perangkat.
  /// "Lanjut tanpa akun" (email kosong) tidak dianggap akun berbeda.
  bool butuhResetUntuk(String email) {
    final lama = _p.emailAkun.trim().toLowerCase();
    final baru = email.trim().toLowerCase();
    return _p.sudahOnboarding &&
        lama.isNotEmpty &&
        baru.isNotEmpty &&
        lama != baru;
  }

  /// Menghapus semua data lama lalu memulai usaha baru untuk [email].
  /// Setelah ini, panggil AppDependencies.mulaiUlang agar semua
  /// repository dibuat ulang dari penyimpanan yang sudah bersih.
  Future<void> mulaiAkunBaru(String email) async {
    await _service.hapusSemuaData();
    _gagal = 0;
    _terkunciHingga = null;
    await simpan(PengaturanUsaha(
      sudahIntro: true,
      sudahMasuk: true,
      emailAkun: email.trim(),
    ));
    _modePemilik = true;
    notifyListeners();
  }

  /// Menyimpan data usaha + PIN sekaligus di akhir setup awal.
  /// [saldoAwal] = uang kas yang dimiliki saat mulai (catatan saja).
  Future<bool> selesaiSetup({
    required String namaUsaha,
    required String jenisUsaha,
    required String namaPemilik,
    required int saldoAwal,
    required int batasAman,
    required String pin,
  }) async {
    if (!pinSah(pin)) return false;
    final garam = _garamBaru();
    await simpan(_p.copyWith(
      namaUsaha: namaUsaha.trim(),
      jenisUsaha: jenisUsaha.trim(),
      namaPemilik: namaPemilik.trim(),
      saldoAwal: saldoAwal < 0 ? 0 : saldoAwal,
      batasAman: batasAman < 0 ? 0 : batasAman,
      pinGaram: garam,
      pinHash: _hash(garam, pin),
      sudahOnboarding: true,
    ));
    _modePemilik = true;
    notifyListeners();
    return true;
  }

  // ------------------------------------------------------------ PIN

  static String _hash(String garam, String pin) =>
      sha256.convert(utf8.encode('$garam:$pin')).toString();

  static String _garamBaru() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static bool pinSah(String pin) => RegExp(r'^\d{4}$').hasMatch(pin);

  bool _cocok(String pin) =>
      _p.punyaPin && _hash(_p.pinGaram, pin) == _p.pinHash;

  /// Membuat PIN pertama kali (onboarding). Gagal bila PIN sudah ada.
  Future<bool> buatPin(String pin) async {
    if (_p.punyaPin || !pinSah(pin)) return false;
    final garam = _garamBaru();
    await simpan(_p.copyWith(pinGaram: garam, pinHash: _hash(garam, pin)));
    _modePemilik = true;
    notifyListeners();
    return true;
  }

  /// Mengganti PIN: wajib tahu PIN lama.
  Future<bool> gantiPin(String lama, String baru) async {
    if (!_modePemilik || !_cocok(lama) || !pinSah(baru)) return false;
    final garam = _garamBaru();
    await simpan(_p.copyWith(pinGaram: garam, pinHash: _hash(garam, baru)));
    return true;
  }

  /// Masuk mode pemilik. Setelah PIN dibuat, PIN wajib cocok.
  bool masukPemilik(String pin) {
    if (sisaKunciDetik > 0) return false;
    if (!_p.punyaPin) {
      _modePemilik = true; // belum ada PIN: hanya terjadi sebelum onboarding
      notifyListeners();
      return true;
    }
    if (!_cocok(pin)) {
      _gagal++;
      if (_gagal >= _maksGagal) {
        _terkunciHingga = DateTime.now().add(_lamaKunci);
        _gagal = 0;
      }
      notifyListeners();
      return false;
    }
    _gagal = 0;
    _terkunciHingga = null;
    _modePemilik = true;
    notifyListeners();
    return true;
  }

  /// Kembali ke staf. Ditolak bila belum ada PIN (tidak akan bisa
  /// kembali jadi pemilik).
  bool jadiStaf() {
    if (!_p.punyaPin) return false;
    _modePemilik = false;
    notifyListeners();
    return true;
  }
}
