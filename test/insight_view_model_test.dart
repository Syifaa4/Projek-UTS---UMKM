import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umkm_copilot/data/repositories/insight_repository.dart';
import 'package:umkm_copilot/data/repositories/keuangan_repository.dart';
import 'package:umkm_copilot/data/repositories/napas_repository.dart';
import 'package:umkm_copilot/data/repositories/pesanan_repository.dart';
import 'package:umkm_copilot/data/repositories/produk_repository.dart';
import 'package:umkm_copilot/data/repositories/profil_repository.dart';
import 'package:umkm_copilot/data/repositories/restok_repository.dart';
import 'package:umkm_copilot/data/repositories/riwayat_repository.dart';
import 'package:umkm_copilot/data/repositories/supplier_repository.dart';
import 'package:umkm_copilot/data/repositories/tabungan_repository.dart';
import 'package:umkm_copilot/data/services/dagira_service.dart';
import 'package:umkm_copilot/domain/models/insight.dart';
import 'package:umkm_copilot/domain/models/penjualan.dart';
import 'package:umkm_copilot/domain/models/produk.dart';
import 'package:umkm_copilot/domain/tanggal.dart';
import 'package:umkm_copilot/ui/insight/insight_view_model.dart';

class _ServiceGagal extends DagiraService {
  _ServiceGagal() : super(jeda: Duration.zero);

  @override
  Future<List<Map<String, dynamic>>> ambilInsight() async =>
      throw Exception('gagal');
}

/// Merakit repository sungguhan di atas satu service.
class _Rakitan {
  _Rakitan(DagiraService s) {
    profil = ProfilRepository(s);
    tabungan = TabunganRepository(s);
    produk = ProdukRepository(s);
    pesanan = PesananRepository(s);
    keuangan = KeuanganRepository(s, profil, tabungan);
    restok = RestokRepository(
      produk: produk,
      supplier: SupplierRepository(s),
      keuangan: keuangan,
      pesanan: pesanan,
      profil: profil,
      riwayat: RiwayatRepository(),
    );
    napas = NapasRepository(
      keuangan: keuangan,
      profil: profil,
      pesanan: pesanan,
      produk: produk,
      restok: restok,
    );
    insight = InsightRepository(
      service: s,
      profil: profil,
      produk: produk,
      keuangan: keuangan,
      restok: restok,
      pesanan: pesanan,
      tabungan: tabungan,
      napas: napas,
    );
    vm = InsightViewModel(insight: insight);
  }

  late final ProfilRepository profil;
  late final TabunganRepository tabungan;
  late final ProdukRepository produk;
  late final PesananRepository pesanan;
  late final KeuanganRepository keuangan;
  late final RestokRepository restok;
  late final NapasRepository napas;
  late final InsightRepository insight;
  late final InsightViewModel vm;
}

const _minyak = Produk(
  id: 'p1', nama: 'Minyak', kategori: 'Sembako', satuan: 'pcs',
  supplierId: '', hargaBeli: 30000, hargaJual: 36000, stok: 2,
  rataJualHarian: 0, leadTime: 2, kelipatan: 1,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('load selesai: tidak loading, tidak error, tips tersedia', () async {
    final r = _Rakitan(DagiraService(jeda: Duration.zero));
    await r.vm.load();
    expect(r.vm.isLoading, isFalse);
    expect(r.vm.error, isNull);
    expect(r.vm.tips.length, greaterThanOrEqualTo(5));
  });

  test('gagal memuat: error terisi dan loading berhenti', () async {
    final r = _Rakitan(_ServiceGagal());
    await r.vm.load();
    expect(r.vm.isLoading, isFalse);
    expect(r.vm.error, isNotNull);
  });

  test('usaha baru: tidak ada yang perlu perhatian, ada panduan memulai',
      () async {
    final r = _Rakitan(DagiraService(jeda: Duration.zero));
    await r.vm.load();
    expect(r.vm.perluPerhatian, isEmpty);
    expect(r.vm.kabar.map((i) => i.id), contains('mulai_produk'));
  });

  test('stok kritis muncul sebagai perlu perhatian', () async {
    final r = _Rakitan(DagiraService(jeda: Duration.zero));
    r.produk.tambah(_minyak);
    for (final d in [2, 1, 0]) {
      r.keuangan.catatPenjualan([
        Penjualan(tgl: hariLalu(d), produkId: 'p1', qty: 10, nominal: 360000),
      ]);
    }
    await r.vm.load();
    final stok = r.vm.perluPerhatian.where((i) => i.id == 'stok_p1');
    expect(stok, isNotEmpty);
    expect(stok.first.tingkat, TingkatInsight.penting);
  });

  test('staf tidak melihat peringatan uang', () async {
    final r = _Rakitan(DagiraService(jeda: Duration.zero));
    r.produk.tambah(_minyak);
    await r.vm.load();
    expect(r.vm.perluPerhatian.map((i) => i.id), contains('kas_habis'));

    await r.profil.buatPin('1234');
    r.profil.jadiStaf();
    expect(r.vm.perluPerhatian.map((i) => i.id), isNot(contains('kas_habis')));
  });

  test('ViewModel memberi tahu layar saat data usaha berubah', () async {
    final r = _Rakitan(DagiraService(jeda: Duration.zero));
    await r.vm.load();
    var n = 0;
    r.vm.addListener(() => n++);
    r.produk.tambah(_minyak);
    expect(n, greaterThan(0));
  });
}