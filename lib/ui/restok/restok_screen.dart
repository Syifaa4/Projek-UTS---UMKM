import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/keuangan_repository.dart';
import '../../data/repositories/pesanan_repository.dart';
import '../../data/repositories/produk_repository.dart';
import '../../data/repositories/profil_repository.dart';
import '../../data/repositories/restok_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../checklist/checklist_screen.dart';
import '../core/widgets/async_body.dart';
import '../core/widgets/common.dart';
import 'rekomendasi_tab.dart';
import 'restok_view_model.dart';
import 'supplier_tab.dart';

/// Pusat restok: Usulan robot -> Pesanan (kirim WhatsApp, terima barang)
/// -> Supplier (nomor WhatsApp tempat kulakan).
class RestokScreen extends StatefulWidget {
  const RestokScreen({super.key, this.tabAwal = 0});

  /// 0 usulan, 1 pesanan, 2 supplier.
  final int tabAwal;

  @override
  State<RestokScreen> createState() => _RestokScreenState();
}

class _RestokScreenState extends State<RestokScreen> {
  late final RestokViewModel _vm;
  late int _tab = widget.tabAwal;

  @override
  void initState() {
    super.initState();
    _vm = RestokViewModel(
      restok: context.read<RestokRepository>(),
      produk: context.read<ProdukRepository>(),
      supplier: context.read<SupplierRepository>(),
      keuangan: context.read<KeuanganRepository>(),
      pesanan: context.read<PesananRepository>(),
      profil: context.read<ProfilRepository>(),
    );
    _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Restok')),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => AsyncBody(
          isLoading: _vm.isLoading,
          error: _vm.error,
          onRetry: _vm.load,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: ChipTabs(
                labels: [
                  _vm.jumlahUsulan > 0
                      ? 'Usulan (${_vm.jumlahUsulan})'
                      : 'Usulan',
                  _vm.jumlahPesanan > 0
                      ? 'Pesanan (${_vm.jumlahPesanan})'
                      : 'Pesanan',
                  'Supplier',
                ],
                index: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
            ),
            Expanded(
              child: switch (_tab) {
                0 => RekomendasiTab(
                    vm: _vm,
                    keDaftarPesanan: () => setState(() => _tab = 1),
                  ),
                1 => const ChecklistScreen(),
                _ => SupplierTab(vm: _vm),
              },
            ),
          ]),
        ),
      ),
    );
  }
}