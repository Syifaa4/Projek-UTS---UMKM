import 'package:flutter/material.dart';

import 'state_view.dart';

/// Pembungkus status halaman: memuat, gagal, atau tampilkan isi.
class AsyncBody extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.child,
  });

  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return StateView(
        gambar: 'assets/images/no-internet.png',
        judul: 'Gagal memuat data',
        pesan: error!,
        tombol: 'Coba lagi',
        aksi: onRetry,
      );
    }
    return child;
  }
}
