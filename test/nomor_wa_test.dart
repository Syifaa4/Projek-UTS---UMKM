import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_copilot/domain/nomor_wa.dart';

void main() {
  test('normalisasi berbagai cara orang mengetik nomor', () {
    expect(normalisasiWa('0812-3456-7890'), '6281234567890');
    expect(normalisasiWa('+62 812 3456 7890'), '6281234567890');
    expect(normalisasiWa('812 3456 7890'), '6281234567890');
    expect(normalisasiWa('0062 812 3456 7890'), '6281234567890');
    expect(normalisasiWa('6281234567890'), '6281234567890');
  });

  test('nomor sah / tidak sah', () {
    expect(waSah('6281234567890'), true);
    expect(waSah('62'), false);
    expect(waSah(''), false);
    expect(waSah('abc'), false);
    expect(waSah('0812345678'), false); // belum dinormalisasi
  });
}
