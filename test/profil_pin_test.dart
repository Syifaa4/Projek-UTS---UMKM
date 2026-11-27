import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umkm_copilot/data/repositories/profil_repository.dart';
import 'package:umkm_copilot/data/services/dagira_service.dart';

void main() {
  late ProfilRepository profil;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    profil = ProfilRepository(DagiraService(jeda: Duration.zero));
    await profil.muat();
  });

  test('usaha baru: saldo awal 0, belum onboarding, belum ada PIN', () {
    expect(profil.pengaturan.saldoAwal, 0);
    expect(profil.pengaturan.sudahOnboarding, false);
    expect(profil.punyaPin, false);
  });

  test('PIN tidak tersimpan polos', () async {
    await profil.buatPin('1234');
    expect(profil.pengaturan.pinHash, isNot('1234'));
    expect(profil.pengaturan.pinHash.length, 64);
  });

  test('staf tidak bisa jadi pemilik tanpa PIN benar', () async {
    await profil.buatPin('1234');
    expect(profil.jadiStaf(), true);
    expect(profil.izin.lihatSaldoDanUntung, false);
    expect(profil.masukPemilik(''), false);
    expect(profil.masukPemilik('0000'), false);
    expect(profil.modePemilik, false);
    expect(profil.masukPemilik('1234'), true);
    expect(profil.izin.lihatSaldoDanUntung, true);
  });

  test('5x salah => terkunci walau lalu PIN benar', () async {
    await profil.buatPin('1234');
    profil.jadiStaf();
    for (var i = 0; i < 5; i++) {
      profil.masukPemilik('9999');
    }
    expect(profil.sisaKunciDetik, greaterThan(0));
    expect(profil.masukPemilik('1234'), false);
  });

  test('tidak bisa jadi staf sebelum PIN dibuat', () {
    expect(profil.jadiStaf(), false);
  });

  test('ganti PIN butuh PIN lama', () async {
    await profil.buatPin('1234');
    expect(await profil.gantiPin('0000', '5678'), false);
    expect(await profil.gantiPin('1234', '5678'), true);
    profil.jadiStaf();
    expect(profil.masukPemilik('5678'), true);
  });
}
