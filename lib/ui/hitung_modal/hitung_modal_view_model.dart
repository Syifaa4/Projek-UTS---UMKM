import 'package:flutter/foundation.dart';

import '../../domain/hitung_modal.dart';

/// Satu baris isian komponen biaya di layar.
class BarisModal {
  BarisModal(this.id, {this.nama = '', this.biaya});

  final int id;
  String nama;
  int? biaya;

  bool get kosong => nama.trim().isEmpty && biaya == null;
}

/// ViewModel layar Hitung modal. Tidak memakai repository: murni
/// kalkulator, jadi tidak ada data yang dimuat. `isLoading`, `error`, dan
/// `load()` ada agar seragam dengan ViewModel halaman lain.
class HitungModalViewModel extends ChangeNotifier {
  // DIUBAH: tanpa parameter; jenis dan jumlah awal diisi di field di bawah.
  HitungModalViewModel() {
    _isiBarisAwal();
  }

  static const List<int> pilihanMarkup = [20, 30, 50];

  bool isLoading = false;
  String? error;

  Future<void> load() async {}

  // DIUBAH: nilai awal langsung di field.
  JenisModal _jenis = JenisModal.diolah;
  int _jumlahJadi = 1;
  int _markup = 30;
  bool _pakaiHargaJual = true;
  int _seq = 0;
  final List<BarisModal> _baris = [];

  JenisModal get jenis => _jenis;
  int get jumlahJadi => _jumlahJadi;
  int get markup => _markup;
  bool get pakaiHargaJual => _pakaiHargaJual;
  List<BarisModal> get baris => List.unmodifiable(_baris);

  void _isiBarisAwal() {
    for (var i = 0; i < _jenis.petunjukBaris.length; i++) {
      _baris.add(BarisModal(++_seq));
    }
  }

  /// Contoh isi (placeholder) untuk baris ke-[i].
  String petunjuk(int i) {
    final p = _jenis.petunjukBaris;
    return i < p.length ? p[i] : 'Biaya lain';
  }

  /// Pindah jenis. Isian yang sudah diketik tidak dihapus.
  void pilihJenis(JenisModal j) {
    if (j == _jenis) return;
    final adaIsi = _baris.any((b) => !b.kosong);
    _jenis = j;
    if (!adaIsi) {
      _baris.clear();
      _isiBarisAwal();
    }
    notifyListeners();
  }

  void tambahBaris() {
    _baris.add(BarisModal(++_seq));
    notifyListeners();
  }

  void hapusBaris(int id) {
    if (_baris.length <= 1) return;
    _baris.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  void ubahNama(int id, String nama) {
    for (final b in _baris) {
      if (b.id == id) b.nama = nama;
    }
    notifyListeners();
  }

  void ubahBiaya(int id, int? biaya) {
    for (final b in _baris) {
      if (b.id == id) b.biaya = biaya;
    }
    notifyListeners();
  }

  void setJumlah(int v) {
    _jumlahJadi = v < 0 ? 0 : v;
    notifyListeners();
  }

  void setMarkup(int persen) {
    if (persen == _markup) return;
    _markup = persen;
    notifyListeners();
  }

  void setPakaiHargaJual(bool v) {
    _pakaiHargaJual = v;
    notifyListeners();
  }

  // ------------------------------------------------------------ hasil

  /// Baris sudah diberi nama tapi harganya belum diisi.
  bool tanpaHarga(BarisModal b) => !b.kosong && b.biaya == null;

  HasilModal get hasil => hitungModal(
        komponen: [
          for (final b in _baris) KomponenModal(nama: b.nama, biaya: b.biaya),
        ],
        jumlahJadi: _jumlahJadi,
      );

  int get saranHarga => saranHargaJual(hasil.modalPerUnit, _markup);
  int get untungSaran => saranHarga - hasil.modalPerUnit;
  int? get markupSaran =>
      markupPersen(hasil.modalPerUnit, saranHarga)?.round();

  bool get bisaPakai => hasil.lengkap && hasil.modalPerUnit > 0;

  /// Alasan tombol Pakai belum aktif; null bila sudah bisa.
  String? get alasanBelumBisa {
    final h = hasil;
    if (h.jumlahKomponen == 0) return 'Isi minimal satu biaya.';
    if (h.tanpaHarga.isNotEmpty) {
      return 'Lengkapi biaya: ${h.tanpaHarga.join(', ')}.';
    }
    if (h.jumlahJadi < 1) return 'Isi jumlah jadi minimal 1.';
    if (h.modalPerUnit <= 0) return 'Modal masih Rp 0. Periksa biayanya.';
    return null;
  }

  PakaiModal get hasilPakai => PakaiModal(
        modal: hasil.modalPerUnit,
        hargaJual: (_pakaiHargaJual && saranHarga > 0) ? saranHarga : null,
      );
}