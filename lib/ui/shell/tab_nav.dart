import 'package:flutter/material.dart';

/// Nomor tab di AppShell.
abstract final class TabAplikasi {
  static const beranda = 0;
  static const produk = 1;
  static const catat = 2;
  static const restok = 3;
  static const profil = 4;
}

/// Pindah tab. [sub] dipakai tab Restok: 0 usulan, 1 pesanan, 2 supplier.
typedef GotoTab = void Function(int tab, {int sub});

/// Membuka layar (Tabungan, Profil) sebagai halaman penuh dengan tombol kembali.
Future<void> bukaHalaman(BuildContext context, String judul, Widget isi) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(appBar: AppBar(title: Text(judul)), body: isi),
    ),
  );
}