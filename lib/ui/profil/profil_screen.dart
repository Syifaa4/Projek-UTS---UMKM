import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/profil_repository.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import '../core/widgets/glass.dart';
import '../core/widgets/pin_dialog.dart';
import '../shell/tab_nav.dart';
import '../tabungan/tabungan_screen.dart';
import 'profil_view_model.dart';

/// Profil: info usaha, peran, tabungan, supplier, tampilan, keluar.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key, required this.onGoto});

  /// Pindah tab (mis. ke Restok > Supplier).
  final GotoTab onGoto;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late final ProfilViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ProfilViewModel(
      profil: context.read<ProfilRepository>(),
      tema: context.read<ThemeController>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _snack(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _gantiPeran() async {
    if (_vm.pemilik) {
      final pesan = _vm.jadiStaf();
      if (pesan != null) _snack(pesan);
      return;
    }
    if (!_vm.punyaPin) {
      _vm.masukPemilik('');
      return;
    }
    final pin = await tampilkanDialogPin(context);
    if (pin == null || !mounted) return;
    _snack(_vm.masukPemilik(pin));
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu akan kembali ke layar masuk.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin == true) await _vm.keluar();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => AsyncBody(
        isLoading: _vm.isLoading,
        error: _vm.error,
        onRetry: _vm.load,
        child: _isi(context),
      ),
    );
  }

  Widget _isi(BuildContext context) {
    final c = context.dg;
    final p = _vm.pengaturan;
    final pemilik = _vm.pemilik;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.brand, c.accent],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white,
              child: Text(_vm.inisial,
                  style: TextStyle(
                      color: c.brand,
                      fontSize: 26,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.namaUsaha,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(p.jenisUsaha,
                        style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(_vm.labelPeran,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Akun'),
              subtitle:
                  Text(p.emailAkun.isEmpty ? 'Tanpa akun' : p.emailAkun),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: const Text('Uang kas awal'),
              trailing: Text(pemilik ? rp(p.saldoAwal) : 'Rp ••••',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.savings_outlined),
              title: const Text('Tabungan'),
              subtitle: Text(pemilik
                  ? 'Dana yang kamu sisihkan untuk listrik, sewa, dan lainnya'
                  : 'Hanya bisa dilihat pemilik'),
              trailing: const Icon(Icons.chevron_right),
              enabled: pemilik,
              onTap: () =>
                  bukaHalaman(context, 'Tabungan', const TabunganScreen()),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Supplier'),
              subtitle: const Text('Nomor WhatsApp tempat kulakan'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => widget.onGoto(TabAplikasi.restok, sub: 2),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(pemilik ? Icons.badge_outlined : Icons.lock_open),
              title:
                  Text(pemilik ? 'Pindah ke mode staf' : 'Masuk mode pemilik'),
              subtitle: Text(pemilik
                  ? 'Saldo dan keputusan restok disembunyikan'
                  : 'Butuh PIN pemilik'),
              onTap: _gantiPeran,
            ),
          ]),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Mode gelap'),
              value: _vm.gelap,
              onChanged: _vm.setGelap,
            ),
            const Divider(height: 1),
            SwitchListTile(
              secondary: const Icon(Icons.text_fields),
              title: const Text('Teks lebih besar'),
              value: _vm.teksBesar,
              onChanged: _vm.setBesar,
            ),
          ]),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            foregroundColor: c.keluar,
            side: BorderSide(color: c.keluar.withValues(alpha: 0.5)),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: _keluar,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}