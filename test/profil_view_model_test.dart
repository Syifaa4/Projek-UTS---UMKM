import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umkm_copilot/data/repositories/profil_repository.dart';
import 'package:umkm_copilot/data/services/dagira_service.dart';
import 'package:umkm_copilot/ui/core/theme/theme_controller.dart';
import 'package:umkm_copilot/ui/profil/profil_view_model.dart';

void main() {
  late ProfilRepository profil;
  late ThemeController tema;
  late ProfilViewModel vm;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    profil = ProfilRepository(DagiraService(jeda: Duration.zero));
    await profil.muat();
    await profil.selesaiSetup(
      namaUsaha: 'Kopi Senja',
      jenisUsaha: 'Minuman',
      namaPemilik: 'Budi',
      saldoAwal: 1000000,
      batasAman: 0,
      pin: '1234',
    );
    tema = ThemeController();
    vm = ProfilViewModel(profil: profil, tema: tema);
  });

  tearDown(() => vm.dispose());

  test('load selesai tanpa error', () async {
    await vm.load();
    expect(vm.isLoading, isFalse);
    expect(vm.error, isNull);
  });

  test('menampilkan info usaha dan peran', () {
    expect(vm.pengaturan.namaUsaha, 'Kopi Senja');
    expect(vm.inisial, 'K');
    expect(vm.pemilik, isTrue);
    expect(vm.labelPeran, 'Budi · Pemilik');
  });

  test('pindah ke staf, lalu butuh PIN yang benar untuk kembali', () {
    expect(vm.jadiStaf(), isNotNull);
    expect(vm.pemilik, isFalse);
    expect(vm.labelPeran, 'Budi · Staf');

    expect(vm.masukPemilik('0000'), 'PIN salah.');
    expect(vm.pemilik, isFalse);

    expect(vm.masukPemilik('1234'), 'Mode pemilik aktif.');
    expect(vm.pemilik, isTrue);
  });

  test('lima kali salah PIN mengunci sementara', () {
    vm.jadiStaf();
    for (var i = 0; i < 4; i++) {
      expect(vm.masukPemilik('0000'), 'PIN salah.');
    }
    expect(vm.masukPemilik('0000'), contains('Terlalu banyak salah'));
    // Saat terkunci, PIN benar pun ditolak.
    expect(vm.masukPemilik('1234'), contains('Terlalu banyak salah'));
    expect(vm.pemilik, isFalse);
  });

  test('mode gelap dan teks besar diteruskan ke tema', () async {
    await vm.setGelap(true);
    await vm.setBesar(true);
    expect(vm.gelap, isTrue);
    expect(vm.teksBesar, isTrue);
    expect(tema.isDark, isTrue);
  });

  test('keluar menandai akun belum masuk, data usaha tetap', () async {
    await profil.masuk('budi@email.com');
    expect(vm.pengaturan.sudahMasuk, isTrue);
    await vm.keluar();
    expect(vm.pengaturan.sudahMasuk, isFalse);
    expect(vm.pengaturan.namaUsaha, 'Kopi Senja');
  });
}