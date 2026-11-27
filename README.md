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


## 5. Demo Aplikasi
https://drive.google.com/file/d/1F9xSXVpRmwNjMqZ3CQmuBGdy0vYVcYTo/view?usp=sharing

## 6. Tangkapan layar

> **TODO sebelum kumpul:** ambil screenshot dari aplikasi yang berjalan, simpan di `docs/screenshots/` dengan nama berikut.

<table>
  <tr>
    <th align="center">Beranda</th>
    <th align="center">Produk</th>
    <th align="center">Catat</th>
    <th align="center">Restok</th>
    <th align="center">Profil</th>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/c127a94b-6938-47bc-b509-4109baff9fcc" alt="Beranda" width="160"></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/940dfa16-cf80-494e-ab25-d54e83ce2eb3" alt="Produk" width="160"></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/3cd914ad-f433-4c00-9e6f-014584794c56" alt="Catat" width="160"></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/db8f9641-31ca-4010-ad10-c1e3c7f23447" alt="Restok" width="160"></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/357042b7-6430-49dc-b381-aa46e096b9c0" alt="Profil" width="160"></td>
  </tr>
</table>

**Beranda sebelum dan sesudah item checklist dicentang** (badge Restok dan angka "Pesanan belum diterima" berubah):

<table>
  <tr>
    <th align="center">Sebelum dicentang</th>
    <th align="center">Sesudah dicentang</th>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/user-attachments/assets/16b6a83c-dabf-499f-ae2a-aefd6eb7cece" alt="Sebelum dicentang" width="200"></td>
    <td align="center"><img src="https://github.com/user-attachments/assets/b91ec54e-2305-469c-8a08-c0671cb5ba25" alt="Sesudah dicentang" width="200"></td>
  </tr>
</table>

## 7. Hasil pengujian

> **TODO:** jalankan `flutter test` lalu tempel output aslinya di sini.

```
flutter test
00:06 +80: All tests passed!
```

`flutter analyze` harus bersih. Cakupan tes: kalkulator restok, nomor dan pesan WhatsApp, struk, repository produk, alur restok, pencatatan keuangan, PIN, ViewModel Checklist, Restok, Tabungan, Profil, Napas, Insight, dan kalkulator napas usaha, dan kalkulator hitung modal.

## 8. Menjalankan

```bash
flutter pub get
flutter run                          # usaha baru, kosong
flutter run --dart-define=DEMO=true  # data contoh (10 produk, 14 hari penjualan)
flutter test
flutter analyze
```

Mode `DEMO=true` perlu dipakai untuk melihat usulan restok dan ramalan kas, karena keduanya butuh minimal 3 hari data penjualan.

## 9. Arsitektur singkat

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

## 10. Batasan yang diketahui

- Data hanya tersimpan **lokal** di perangkat dan hilang bila aplikasi dihapus. Arsitektur Service disiapkan agar mudah diganti cloud.
- Layar masuk adalah **akun contoh**; belum tersambung ke server.
- Tabungan hanya **catatan alokasi**; tidak ada uang riil di aplikasi.
- Ramalan kas dan usulan restok adalah perkiraan dari data yang dicatat pemilik.
