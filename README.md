# DAGIRA — Copilot Keputusan Harian UMKM

> Tugas Flutter: aplikasi berarsitektur berlapis (tema bebas)
> Penyusun: **Syifa Nurul Afifah — 20240040286 - TI24 G** 

DAGIRA membantu pemilik usaha mikro dan kecil memutuskan **apa yang perlu dibeli, berapa banyak, dan apakah uangnya cukup**. Prinsipnya: *catat sekali, sisanya otomatis*. Penjualan dicatat sekali lewat kasir, lalu stok, kas, usulan restok, pesan WhatsApp ke supplier, dan dana tabungan mengikuti.

Dokumentasi lengkap ada di folder [`docs/`](docs/):
- [`docs/PROJECT.md`](docs/PROJECT.md): ruang lingkup, status fitur, keputusan teknis
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): 3 diagram arsitektur (Mermaid)

## 1. Tema dan alasan memilih

**Tema:** pendamping keputusan belanja untuk UMKM yang sadar kas.

**Alasan:** usaha mikro umumnya mencatat di buku tulis atau tidak mencatat sama sekali. Akibatnya belanja stok berdasarkan perasaan (barang laku kosong, modal mengendap di barang lambat) dan uang usaha tercampur dengan kebutuhan rutin. DAGIRA membuat pencatatan jadi hasil sampingan dari pekerjaan sehari-hari, lalu memakai datanya untuk usulan restok yang **tidak pernah melebihi kas yang boleh dipakai**.

## 2. Pemetaan jenis data

| Jenis data | Di DAGIRA | Berkas utama |
|---|---|---|
| **Data Utama** (kategori, jadwal) | `Produk`: nama, kategori, satuan, harga, stok, supplier, waktu tunggu. Juga `Supplier` | `domain/models/produk.dart`, `data/repositories/produk_repository.dart` |
| **Data Aksi** (bisa dicentang) | `PesananRestok`: pesanan ke supplier yang dicentang saat barang tiba. Mencentang menambah stok dan mencatat uang keluar | `domain/models/pesanan_restok.dart`, `data/repositories/pesanan_repository.dart`, `ui/checklist/` |
| **Data Informasi** (kabar/info) | `Insight`: peringatan stok kritis, kas menipis, napas usaha, target tabungan, plus tips | `domain/models/insight.dart`, `data/repositories/insight_repository.dart`, `ui/insight/` |

Semua model bersifat imutabel (field `final`, ada `fromJson()`), dan data dibaca lewat `DagiraService` yang mengembalikan `Future` dengan jeda buatan.

## 3. Navigasi dan layar

| Tab | Isi |
|---|---|
| **Beranda** | Saldo kas, kas tersedia untuk belanja, kartu Napas Usaha, banner "N hal perlu perhatian" (membuka Insight), aksi cepat, stok menipis, pesanan belum diterima, tabungan |
| **Produk** | Daftar produk dengan `SegmentedButton` 3 segmen (Semua / Menipis / Aman) dan chip kategori; tambah, ubah, arsipkan produk |
| **Catat** | Kasir ringan: pilih produk, periksa struk, simpan, riwayat, salin struk; pengeluaran dan omzet harian |
| **Restok** | Tiga bagian: Usulan robot, Pesanan (checklist penerimaan), Supplier. Tab ini memiliki **badge** jumlah pesanan belum diterima |
| **Profil** | Info usaha, peran pemilik/staf (PIN), tabungan, supplier, mode gelap, teks besar |

Layar tambahan: **Insight** (dari banner Beranda), **Napas Usaha** (dari kartu Beranda), **Tabungan** (banyak pos).

## 4. Fitur buatan sendiri

### Insight (data informasi)
Kumpulan kabar dan peringatan yang **dihitung dari data usaha sendiri**, bukan teks tetap: stok kritis, kas menipis, pesanan tertunda, target tabungan, napas usaha. Peringatan diurutkan dari yang paling mendesak, tiap kartu punya tombol aksi satu ketukan (mis. "Tinjau restok"). Pembuatnya adalah kalkulator murni `insight_builder.dart`, sehingga mudah diuji.

### Napas Usaha dan ramalan kas
- **Napas usaha**: berapa hari kas cukup menutup pengeluaran rutin kalau tidak ada penjualan.
- **Ramalan kas 14 hari** dari kebiasaan 14 hari terakhir, dengan grafik.
- **Simulasi restok**: "kalau semua usulan robot disetujui", kas turun pada hari barang tiba.
- Data kurang dari 3 hari tidak diramal. Ini perkiraan kasar, bukan jaminan.

### Belanja sadar-kas
Usulan restok dihitung dari kecepatan jual, waktu tunggu, dan kas. Batas belanja = saldo − pesanan terencana − batas aman − dana tabungan terkunci. Pesan WhatsApp ke supplier terisi otomatis.

### Hitung modal (HPP)
Empat jenis usaha (beli lalu jual, diolah, paket, karya satuan) dihitung dengan satu rumus: total biaya ÷ jumlah jadi. Komponen tanpa harga ditandai dan menghalangi tombol Pakai. Ada saran harga jual dengan untung 20/30/50% yang dibulatkan ke atas. Semua hitungan rule-based. Dibuka dari tombol **Hitung modal** di formulir produk; tombol **Pakai modal ini** mengisi kolom Harga modal (dan Harga jual).

> **Belum dibuat** (tidak ada di aplikasi saat ini): Tanya DAGIRA (AI agent), hitung modal dengan bahasa sehari-hari (AI), Rapor Usaha PDF, struk PDF, pengingat kalender, scan nota. Rencananya ada di `docs/PROJECT.md`.

## 5. Tangkapan layar

> **TODO sebelum kumpul:** ambil screenshot dari aplikasi yang berjalan, simpan di `docs/screenshots/` dengan nama berikut.

| Beranda | Produk | Restok | Insight |
|---|---|---|---|
| ![Beranda](docs/screenshots/beranda.png) | ![Produk](docs/screenshots/produk.png) | ![Restok](docs/screenshots/restok.png) | ![Insight](docs/screenshots/insight.png) |

**Beranda sebelum dan sesudah item checklist dicentang** (badge Restok dan angka "Pesanan belum diterima" berubah):

| Sebelum dicentang | Sesudah dicentang |
|---|---|
| ![Sebelum](docs/screenshots/beranda_sebelum.png) | ![Sesudah](docs/screenshots/beranda_sesudah.png) |

## 6. Hasil pengujian

> **TODO:** jalankan `flutter test` lalu tempel output aslinya di sini.

```
flutter test
00:06 +80: All tests passed!                                                                                                              
```

`flutter analyze` harus bersih. Cakupan tes: kalkulator restok, nomor dan pesan WhatsApp, struk, repository produk, alur restok, pencatatan keuangan, PIN, ViewModel Checklist, Restok, Tabungan, Profil, Napas, Insight, dan kalkulator napas usaha, dan kalkulator hitung modal.

## 7. Menjalankan

```bash
flutter pub get
flutter run                          # usaha baru, kosong
flutter run --dart-define=DEMO=true  # data contoh (10 produk, 14 hari penjualan)
flutter test
flutter analyze
```

Mode `DEMO=true` perlu dipakai untuk melihat usulan restok dan ramalan kas, karena keduanya butuh minimal 3 hari data penjualan.

## 8. Arsitektur singkat

Arsitektur berlapis sesuai panduan resmi Flutter: **View → ViewModel → Repository → Service**, dengan **Domain** (model imutabel dan kalkulator murni). Dependensi didaftarkan di satu tempat, `config/dependencies.dart`, memakai `MultiProvider`. Penyimpanan lokal lewat `shared_preferences`, hanya diakses oleh `DagiraService`. Diagram: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

```
lib/
  config/dependencies.dart     # MultiProvider (service, repository)
  domain/                      # model + kalkulator murni (restok, napas, insight, ...)
  data/services/               # DagiraService: satu-satunya akses penyimpanan
  data/repositories/           # sumber kebenaran per entitas (ChangeNotifier)
  ui/<fitur>/                  # *_screen.dart + *_view_model.dart
test/
docs/
```

## 9. Batasan yang diketahui

- Data hanya tersimpan **lokal** di perangkat dan hilang bila aplikasi dihapus. Arsitektur Service disiapkan agar mudah diganti cloud.
- Layar masuk adalah **akun contoh**; belum tersambung ke server.
- Tabungan hanya **catatan alokasi**; tidak ada uang riil di aplikasi.
- Ramalan kas dan usulan restok adalah perkiraan dari data yang dicatat pemilik.
