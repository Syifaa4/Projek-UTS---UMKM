
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/dependencies.dart';
import '../../data/repositories/profil_repository.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common.dart';

/// Layar masuk CONTOH: belum tersambung ke server, jadi email dan kata
/// sandi hanya dicek bentuknya. Nanti bisa diganti Firebase Auth tanpa
/// mengubah alur layar lain.
class MasukScreen extends StatefulWidget {
  const MasukScreen({super.key});

  @override
  State<MasukScreen> createState() => _MasukScreenState();
}

class _MasukScreenState extends State<MasukScreen> {
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  String? _errEmail, _errSandi;
  bool _lihat = false;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    final email = _email.text.trim();
    final okEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    final okSandi = _sandi.text.length >= 6;
    setState(() {
      _errEmail = okEmail ? null : 'Isi email yang benar, mis. nama@email.com';
      _errSandi = okSandi ? null : 'Kata sandi minimal 6 karakter';
    });
    if (!okEmail || !okSandi) return;

    final profil = context.read<ProfilRepository>();
    if (profil.butuhResetUntuk(email)) {
      final lanjut = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ganti akun?'),
          content: Text(
              'Perangkat ini menyimpan data usaha "${profil.pengaturan.namaUsaha}" '
              'milik ${profil.pengaturan.emailAkun}. Masuk dengan email lain '
              'akan menghapus data itu dan memulai usaha baru.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(140, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus & mulai baru'),
            ),
          ],
        ),
      );
      if (lanjut != true || !mounted) return;
      await profil.mulaiAkunBaru(email);
      if (!mounted) return;
      AppDependencies.mulaiUlang(context);
      return;
    }
    profil.masuk(email);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset('assets/images/logo.png',
                        height: 64,
                        errorBuilder: (_, _, _) => Text('DAGIRA',
                            style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                color: c.accent))),
                  ),
                  const SizedBox(height: 28),
                  const Text('Selamat datang 👋',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text('Masuk untuk mulai mengelola usahamu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.textSecondary)),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: dekorasi(context, 'Email', error: _errEmail),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _sandi,
                    obscureText: !_lihat,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _masuk(),
                    decoration:
                        dekorasi(context, 'Kata sandi', error: _errSandi)
                            .copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_lihat
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _lihat = !_lihat),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(onPressed: _masuk, child: const Text('Masuk')),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        context.read<ProfilRepository>().masuk(''),
                    child: const Text('Lanjut tanpa akun'),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.chip,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline,
                              size: 18, color: c.textSecondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Mode uji coba: akun belum tersambung ke server, jadi email dan kata sandi apa pun (sandi minimal 6 karakter) diterima.',
                              style: TextStyle(
                                  color: c.textSecondary,
                                  fontSize: 12,
                                  height: 1.4),
                            ),
                          ),
                        ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
