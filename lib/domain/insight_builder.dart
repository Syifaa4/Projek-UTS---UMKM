import 'format_rupiah.dart';
import 'models/insight.dart';
import 'napas_usaha.dart';

/// Tenggat tabungan yang dianggap "dekat" (hari).
const int ambangTargetHari = 14;

class StokGenting {
  const StokGenting({
    required this.produkId,
    required this.nama,
    required this.stok,
    required this.satuan,
    required this.sisaHari,
    required this.kritis,
  });

  final String produkId, nama, satuan;
  final int stok;
  final double sisaHari;
  final bool kritis;
}

class TargetMenipis {
  const TargetMenipis({
    required this.id,
    required this.nama,
    required this.sisaHari,
    required this.kurang,
  });

  final String id, nama;

  /// Negatif = tenggat sudah lewat.
  final int sisaHari;
  final int kurang;
}

/// Potret kondisi usaha saat ini (bahan untuk [bangunInsight]).
class KondisiUsaha {
  const KondisiUsaha({
    this.adaProduk = false,
    this.terhitung = 0,
    this.stok = const [],
    this.bolehLihatUang = true,
    this.kasTersedia = 0,
    this.biayaUsulan = 0,
    this.pesananTertunda = 0,
    this.hariPesananTertua = 0,
    this.target = const [],
    this.pertumbuhan,
    this.statusNapas = StatusNapas.belumCukupData,
    this.napasHari,
    this.hariHabis,
  });

  final bool adaProduk;

  /// Jumlah produk yang sudah punya cukup data jual untuk dihitung.
  final int terhitung;

  /// Hanya produk kritis atau waspada.
  final List<StokGenting> stok;

  /// false (staf) = peringatan uang tidak dibuat.
  final bool bolehLihatUang;
  final int kasTersedia;
  final int biayaUsulan;
  final int pesananTertunda;
  final int hariPesananTertua;
  final List<TargetMenipis> target;

  /// Persen naik/turun omzet dibanding pekan lalu; null jika tidak ada data.
  final double? pertumbuhan;

  final StatusNapas statusNapas;

  /// Hari kas menutup pengeluaran rutin tanpa penjualan; null bila tidak diketahui.
  final double? napasHari;

  /// Hari pertama kas diperkirakan minus; null bila tidak minus.
  final int? hariHabis;
}

/// Mengubah kondisi usaha menjadi daftar peringatan, paling mendesak di atas.
List<Insight> bangunInsight(KondisiUsaha k) {
  final hasil = <Insight>[];

  // ---- usaha baru / data belum cukup
  if (!k.adaProduk) {
    hasil.add(const Insight(
      id: 'mulai_produk',
      judul: 'Mulai dari produk',
      isi: 'Tambahkan produk dagangan kamu, lalu catat penjualan. '
          'DAGIRA mulai menghitung restok setelah ada data penjualan.',
      jenis: JenisInsight.mulai,
      tingkat: TingkatInsight.info,
      aksi: AksiInsight.tambahProduk,
    ));
  } else if (k.terhitung == 0) {
    hasil.add(const Insight(
      id: 'data_belum_cukup',
      judul: 'Data penjualan belum cukup',
      isi: 'Robot butuh penjualan minimal 3 hari berbeda untuk menghitung '
          'restok. Catat penjualan setiap hari.',
      jenis: JenisInsight.mulai,
      tingkat: TingkatInsight.info,
      aksi: AksiInsight.catatPenjualan,
    ));
  }

  // ---- stok
  final urut = [...k.stok]..sort((a, b) => a.sisaHari.compareTo(b.sisaHari));
  for (final s in urut) {
    final habis = s.stok <= 0;
    final hari = s.sisaHari.ceil();
    hasil.add(Insight(
      id: 'stok_${s.produkId}',
      judul: habis
          ? '${s.nama} habis'
          : (s.kritis ? '${s.nama} hampir habis' : '${s.nama} mulai menipis'),
      isi: habis
          ? 'Stok kosong. Pesan sekarang agar tidak kehilangan penjualan.'
          : 'Stok tinggal ${s.stok} ${s.satuan}, '
              'cukup sekitar ${hari < 1 ? 1 : hari} hari.',
      jenis: JenisInsight.stok,
      tingkat: s.kritis ? TingkatInsight.penting : TingkatInsight.perhatian,
      aksi: AksiInsight.tinjauRestok,
    ));
  }

  // ---- pesanan belum diterima
  if (k.pesananTertunda > 0) {
    final lama = k.hariPesananTertua >= 2;
    hasil.add(Insight(
      id: 'pesanan_tertunda',
      judul: lama
          ? '${k.pesananTertunda} pesanan belum diterima'
          : '${k.pesananTertunda} pesanan dalam perjalanan',
      isi: lama
          ? 'Yang tertua dipesan ${k.hariPesananTertua} hari lalu. Kalau '
              'barangnya sudah tiba, centang supaya stok dan kas diperbarui.'
          : 'Centang saat barang tiba supaya stok dan kas diperbarui.',
      jenis: JenisInsight.pesanan,
      tingkat: lama ? TingkatInsight.perhatian : TingkatInsight.info,
      aksi: AksiInsight.bukaPesanan,
    ));
  }

  // ---- uang (hanya yang boleh melihat saldo)
  if (k.bolehLihatUang) {
    if (k.statusNapas == StatusNapas.kritis) {
      hasil.add(Insight(
        id: 'napas_kritis',
        judul: k.hariHabis == null
            ? 'Napas usaha kritis'
            : 'Kas diperkirakan habis dalam ${k.hariHabis} hari',
        isi: 'Berdasarkan kebiasaan 14 hari terakhir dan pesanan yang '
            'berjalan. Tahan belanja yang belum mendesak atau tambah pemasukan.',
        jenis: JenisInsight.kas,
        tingkat: TingkatInsight.penting,
        aksi: AksiInsight.bukaNapas,
      ));
    } else if (k.statusNapas == StatusNapas.waspada) {
      final h = k.napasHari;
      hasil.add(Insight(
        id: 'napas_waspada',
        judul: h == null
            ? 'Napas usaha perlu diawasi'
            : 'Napas usaha tinggal ±${h.floor()} hari',
        isi: 'Kas mulai tipis dibanding pengeluaran rutin dan pesanan yang '
            'berjalan. Awasi belanja berikutnya.',
        jenis: JenisInsight.kas,
        tingkat: TingkatInsight.perhatian,
        aksi: AksiInsight.bukaNapas,
      ));
    }

    if (k.adaProduk) {
      if (k.kasTersedia <= 0) {
        hasil.add(const Insight(
          id: 'kas_habis',
          judul: 'Kas belanja habis',
          isi: 'Setelah dikurangi batas aman, pesanan terencana, dan dana '
              'tabungan, tidak ada sisa untuk belanja. Usulan restok bisa '
              'tertahan.',
          jenis: JenisInsight.kas,
          tingkat: TingkatInsight.penting,
          aksi: AksiInsight.bukaTabungan,
        ));
      } else if (k.biayaUsulan > k.kasTersedia) {
        hasil.add(Insight(
          id: 'kas_kurang',
          judul: 'Kas belum cukup untuk semua usulan',
          isi: 'Usulan restok butuh ${formatRupiah(k.biayaUsulan)}, kas '
              'belanja tersedia ${formatRupiah(k.kasTersedia)}. Kurangi '
              'jumlah atau pilih yang paling mendesak.',
          jenis: JenisInsight.kas,
          tingkat: TingkatInsight.perhatian,
          aksi: AksiInsight.tinjauRestok,
        ));
      }
    }

    for (final t in k.target) {
      if (t.sisaHari > ambangTargetHari) continue;
      final lewat = t.sisaHari < 0;
      hasil.add(Insight(
        id: 'target_${t.id}',
        judul: lewat
            ? 'Tenggat ${t.nama} sudah lewat'
            : (t.sisaHari == 0
                ? 'Tenggat ${t.nama} hari ini'
                : '${t.nama} tinggal ${t.sisaHari} hari'),
        isi: 'Masih kurang ${formatRupiah(t.kurang)} dari target.',
        jenis: JenisInsight.tabungan,
        tingkat: (lewat || t.sisaHari <= 3)
            ? TingkatInsight.penting
            : TingkatInsight.perhatian,
        aksi: AksiInsight.bukaTabungan,
      ));
    }

    final g = k.pertumbuhan;
    if (g != null && g >= 10) {
      hasil.add(Insight(
        id: 'omzet_naik',
        judul: 'Omzet naik ${g.round()}%',
        isi: 'Dibanding pekan lalu. Pastikan stok barang yang laris tetap aman.',
        jenis: JenisInsight.omzet,
        tingkat: TingkatInsight.info,
      ));
    } else if (g != null && g <= -10) {
      hasil.add(Insight(
        id: 'omzet_turun',
        judul: 'Omzet turun ${g.abs().round()}%',
        isi: 'Dibanding pekan lalu. Cek apakah barang yang biasanya laris '
            'stoknya sempat kosong.',
        jenis: JenisInsight.omzet,
        tingkat: TingkatInsight.perhatian,
        aksi: AksiInsight.tinjauRestok,
      ));
    }
  }

  // Urut: penting > perhatian > info. Urutan awal dipertahankan bila sama.
  final dengan = [for (var i = 0; i < hasil.length; i++) (i, hasil[i])];
  dengan.sort((a, b) {
    final c = a.$2.tingkat.index.compareTo(b.$2.tingkat.index);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in dengan) e.$2];
}