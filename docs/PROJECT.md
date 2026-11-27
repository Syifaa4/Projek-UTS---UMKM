# DAGIRA — Dokumen Proyek & Spesifikasi Teknis

**Aplikasi Copilot Keputusan Harian UMKM**
Tugas Flutter: Aplikasi Berarsitektur Berlapis (Tema Bebas) · Versi 27 November 2026 · Penyusun: [Nama dan NIM]

> **Cara memakai dokumen ini:** acuan ruang lingkup dan daftar periksa progres. Kolom **Status** di §5 dan §6 diperbarui setiap selesai mengerjakan fitur.
> **Catatan status:** status per 27 Nov 2026, dengan asumsi Langkah 5 (ViewModel), 6 (desain) dan 7 (Napas Usaha) sudah dipasang dan `flutter analyze` serta `flutter test` lulus. Kalau belum, ubah statusnya dulu.
> **Kepanjangan nama dan tagline:** [ditentukan tim].

## 1. Ringkasan Produk

DAGIRA adalah aplikasi mobile untuk pemilik usaha mikro dan kecil yang membantu mengambil keputusan harian: apa yang perlu dibeli, berapa banyak, dari siapa, dan apakah uangnya cukup. Prinsipnya **catat sekali, sisanya otomatis**: penjualan dicatat sekali lewat kasir, lalu stok, kas, usulan restok, pesan WhatsApp ke supplier, dan alokasi dana tabungan mengikuti.

Nilai utamanya ada pada keputusan yang memperhitungkan kas: usulan belanja tidak pernah melebihi uang yang boleh dipakai, dan dana yang sudah dialokasikan (listrik, cicilan, dll.) tidak ikut terpakai.

**Prinsip produk:** kasir, stok, dan kas bekerja di belakang sebagai sumber data, sedangkan yang dipakai pemilik setiap hari adalah copilot. Sebuah fitur disebut copilot bila ia menyadari sesuatu tanpa diminta, menyiapkan tindakannya, menunggu persetujuan pemilik, dan dapat dijalankan dengan satu ketukan.

## 2. Latar Belakang dan Masalah

Usaha mikro umumnya mencatat di buku tulis atau tidak mencatat sama sekali. Akibatnya:

1. **Keputusan belanja tidak berdasar data.** Barang laku sering kosong sementara modal mengendap di barang lambat terjual. Uang usaha juga mudah tercampur dengan uang pribadi dan kebutuhan rutin.
2. **Catatan yang tidak ada membuat usaha sulit mengakses pembiayaan**, karena tidak ada laporan keuangan dan riwayat yang bisa dinilai.

Pencatatan terasa sebagai kerja tambahan karena hasilnya tidak langsung terlihat. DAGIRA menjawabnya dengan membuat pencatatan menjadi hasil sampingan dari pekerjaan yang memang dilakukan, dan membuat datanya langsung berguna.

> **TODO sebelum kumpul:** lengkapi dengan sumber rujukan (mis. artikel berita atau penelitian tentang akses pembiayaan UMKM) sesuai format dosen.

## 3. Tujuan Pengembangan

1. Mengurangi stok kosong dan modal yang mengendap lewat usulan restok yang sadar kas.
2. Membuat pencatatan tidak terasa sebagai kerja dua kali.
3. Membantu pemilik memisahkan uang usaha dari dana yang sudah dialokasikan.
4. Membantu pemilik mengetahui modal sebenarnya per produk (HPP). *(Hitung Cepat sudah ada)*
5. Menghasilkan ringkasan usaha dari data harian untuk bahan pengajuan pembiayaan. *(rencana)*
6. Menerapkan arsitektur berlapis Flutter (View, ViewModel, Repository, Service) dengan rapi dan teruji.

## 4. Pengguna Sasaran dan Ruang Lingkup

| Peran | Gambaran | Hak akses |
|---|---|---|
| Pemilik | Pemilik usaha mikro/kecil dengan kios atau konter tetap | Semua fitur: saldo, laba, restok, tabungan, supplier, pengaturan |
| Staf | Penjaga kios atau kasir harian | Mencatat penjualan, menerima barang, melihat stok. Tidak melihat saldo, laba, tabungan, napas usaha |

**Asumsi cakupan:** penjual dengan konter atau kios tetap. Pedagang keliling dan penjual berbasis chat berada di luar cakupan. Asumsi ini perlu dikonfirmasi lewat wawancara pengguna nyata.

**Termasuk (in-scope):** onboarding, masuk (akun contoh), setup usaha dan PIN pemilik; produk dengan kategori dan satuan bebas; kasir ringan dan struk (salin); pengeluaran dan omzet harian; belanja sadar-kas (usulan, persetujuan, pesan WhatsApp, checklist penerimaan); tabungan banyak pos; Insight; Napas Usaha dan ramalan kas; penyimpanan lokal.

**Tidak termasuk (out-of-scope):**

| Fitur | Alasan |
|---|---|
| Database cloud dan sinkronisasi | Ketentuan kuliah mewajibkan penyimpanan lokal; arsitektur disiapkan agar mudah diganti |
| Pembayaran digital, QRIS, transfer | Tabungan hanya catatan alokasi |
| Printer thermal, stok opname, akuntansi lengkap | Di luar fokus |
| Google Calendar API, WhatsApp Business API | Hanya membuka tautan dengan isian otomatis |
| Data pribadi pelanggan | Aplikasi tidak menyimpan identitas pembeli |
| Pengingat piutang, pesanan chat | Sudah umum di aplikasi lain |
| Pengurangan stok bahan baku otomatis | Tahap awal fokus ke modal dan harga jual |
| Scan produk lewat kamera | Ditunda; prototipe kecil setelah fitur inti |
| Pedagang keliling dan penjualan via chat | Di luar asumsi pengguna |

## 5. Pemetaan Terhadap Ketentuan Tugas

| Ketentuan | Rancangan DAGIRA | Status | Catatan / aksi |
|---|---|---|---|
| Data Utama | `Produk` (+ `Supplier`) dan `produk_repository.dart` | **Sudah** | |
| Data Aksi (dicentang) | `PesananRestok`, `copyWith()`, `ChangeNotifier`, checklist `CheckboxListTile` | **Sudah** | |
| Data Informasi | `Insight`: `insight_repository.dart`, `insight.dart`, `insight_view_model.dart`, `insight_screen.dart` | **Sudah** | Peringatan dihitung dari data; tips dari Service |
| Beranda | Menggabungkan produk, pesanan belum selesai, ringkasan kas | **Sudah** | Siapkan screenshot sebelum/sesudah centang |
| Daftar per kategori | Halaman Produk: `SegmentedButton` 3 segmen (Semua/Menipis/Aman) + chip kategori | **Sudah** | Segmen berdasar kondisi stok; kategori lewat chip |
| Checklist | Pesanan dengan `CheckboxListTile`; item tercentang pindah ke Selesai; badge pada tab Restok | **Sudah** | |
| Fitur buatan sendiri | Insight (data informasi) dan Napas Usaha; Tanya DAGIRA menyusul | **Sebagian** | Insight dan Napas sudah; Tanya DAGIRA belum |
| Service | `DagiraService` via `Future.delayed()`; ≥5 data contoh per jenis | **Sudah** | Mode `DEMO=true`: 10 produk, 3 supplier, 6 pesanan, ≥5 pos tabungan, 6 tips, 14 hari penjualan |
| ViewModel | Satu `ChangeNotifier` per halaman (`isLoading`, `error`, `load()`), via `ListenableBuilder` | **Sebagian** | Ada: Home, Checklist, Daftar Produk, Input, Insight, Restok, Tabungan, Profil, Napas, Hitung Modal. Belum: `tanya_dagira_view_model.dart` |
| Dependency | `config/dependencies.dart` dengan `MultiProvider`, `context.read()` | **Sudah** | |
| Test | Minimal satu unit test ViewModel fitur buatan sendiri | **Sudah** | Cek `insight_view_model_test.dart` ada dan lulus |
| README | Format tugas | **Sudah disusun** | Isi screenshot dan output `flutter test` |

### 5.1 Struktur Navigasi

| Tab | Cakupan |
|---|---|
| 1. Beranda | Ringkasan usaha, kartu Napas Usaha, banner Insight, aksi cepat |
| 2. Produk | Daftar produk, `SegmentedButton`, tambah/ubah produk |
| 3. Catat | Kasir ringan, pengeluaran, riwayat |
| 4. Restok | Usulan robot, pesanan (checklist, **berbadge**), supplier |
| 5. Profil | Info usaha, peran, tabungan, tampilan |

> **Selisih dengan rancangan awal:** rancangan awal memakai 4 tab (Beranda, Produk, Restok, Insight). Implementasi memakai 5 tab, dan Insight dibuka dari banner Beranda. Jika dosen mensyaratkan Insight sebagai tab sendiri, ini perlu disesuaikan.

## 6. Daftar Fitur dan Status

| Fitur | Penjelasan | Otomasi | Status |
|---|---|---|---|
| Onboarding, masuk, setup usaha | Alur awal data usaha dan PIN pemilik | Rule-based | Sudah |
| Produk bebas | Tambah, ubah, arsipkan; kategori dan satuan bebas | Rule-based | Sudah |
| Kasir ringan dan struk | Pilih produk, periksa, simpan, riwayat, salin struk | Rule-based | Sudah |
| Pengeluaran dan omzet | Arus kas dengan struk periksa dan riwayat | Rule-based | Sudah |
| Usulan restok | Titik pesan ulang, kelipatan, biaya, peringatan kas | Rule-based | Sudah |
| Pesan WhatsApp ke supplier | Format terisi otomatis, form nomor bila kosong | Rule-based | Sudah |
| Checklist penerimaan barang | Centang menambah stok dan mencatat pengeluaran | Rule-based | Sudah |
| Tabungan banyak pos | Target, tenggat, saran sisih, setor, pakai dana | Rule-based | Sudah |
| Peran pemilik/staf (PIN) | Mode staf menyembunyikan saldo dan keputusan | Rule-based | Sudah |
| Penyimpanan lokal | JSON via `shared_preferences` lewat Service | Rule-based | Sudah |
| Insight | Kabar dan peringatan dari data usaha | Rule-based | Sudah |
| Napas Usaha dan ramalan kas | Ketahanan kas, ramalan 14 hari, simulasi restok | Rule-based | Sudah |
| Struk PDF | Struk dibagikan sebagai PDF 80 mm | Rule-based | Belum (struk baru bisa disalin) |
| Pengingat kalender | Tombol Ingatkan membuka Google Calendar via URL | Rule-based | Belum |
| Rapor Usaha (PDF) | Ringkasan omzet, laba, arus kas, konsistensi catat | Rule-based | Rencana, Lapis 2 |
| Hitung modal (HPP) | Modal per produk untuk 4 jenis usaha + saran harga jual (Hitung Cepat) | Rule-based | Sudah |
| Tanya DAGIRA | Tanya jawab atas data sendiri dengan tool lokal | AI agent | Rencana, Lapis 2 (prioritas AI) |
| Hitung modal bahasa sendiri | Ekstraksi kalimat bebas oleh AI | AI workflow | Rencana, Lapis 3 |
| Scan nota supplier | Foto nota menjadi draf pencocokan pesanan | AI workflow | Rencana, Lapis 3 |
| Alokasi otomatis tabungan | Persentase dari penjualan ke pos tabungan | Rule-based | Rencana, Lapis 3 |
| Scan produk lewat kamera | Kasir bergambar, QR, visual | Rule-based + gambar | Ditunda |

## 7. Arsitektur

Arsitektur berlapis sesuai panduan resmi Flutter. Detail dan diagram Mermaid ada di [`ARCHITECTURE.md`](ARCHITECTURE.md).

| Lapisan | Tanggung jawab | Contoh |
|---|---|---|
| View | Menampilkan state, menerima interaksi (`ListenableBuilder`) | `home_screen.dart` |
| ViewModel | State UI (`isLoading`, `error`, `load()`) | `daftar_produk_view_model.dart` |
| Repository | Sumber kebenaran per entitas, siaran via `ChangeNotifier` | `produk_repository.dart` |
| Service | Satu-satunya pintu penyimpanan | `dagira_service.dart` |
| Domain | Model imutabel dan kalkulator murni | `produk.dart`, `restock_calculator.dart` |

**Alur data antar-repository:**

1. **Penjualan:** menambah saldo (Keuangan), mengurangi stok (Produk), memicu hitung ulang usulan restok.
2. **Batas belanja:** kas tersedia = saldo − pesanan terencana − batas aman − dana tabungan terkunci.
3. **Penerimaan pesanan:** menambah stok, mengubah transaksi terencana menjadi pengeluaran nyata, mengurangi badge tab Restok.

**Penyimpanan lokal:** serialisasi JSON per jenis data memakai `shared_preferences`, hanya diakses `DagiraService`. Repository tidak tahu medium penyimpanan, sehingga migrasi ke cloud hanya mengubah `dagira_service.dart`.

**Napas Usaha (rule-based):** `hitungNapas` memakai 14 hari terakhir, minimal 3 hari berbeda yang punya transaksi. Belanja stok dihitung terpisah dari pengeluaran rutin (dari pesanan berjalan dan usulan robot) agar tidak terhitung dua kali.

## 8. Alur Pengguna

**Awal (sekali):** Perkenalan → Masuk → Setup usaha (nama, jenis usaha, kas awal, PIN) → Beranda.

**A. Menjual:** buka Catat, ketuk produk → layar Periksa dulu → Simpan: stok berkurang, kas bertambah, struk tersimpan di Riwayat dan dapat disalin.

**B. Restok:** robot menghitung produk yang mendekati titik pesan ulang → pemilik menyesuaikan jumlah lalu Setujui atau Tolak (dengan alasan) → pesanan masuk checklist → tombol Pesan via WhatsApp → saat barang tiba, pemilik mencentang: stok bertambah, pengeluaran tercatat, badge berkurang.

**C. Tabungan:** pemilik membuat pos (listrik, sewa, dana darurat) dengan target dan tenggat. Setoran mengunci dana sehingga tidak terhitung sebagai kas belanja.

**D. Napas Usaha:** kartu di Beranda menunjukkan berapa hari kas bertahan; layar penuh menampilkan ramalan 14 hari dan simulasi "jika semua usulan disetujui".

**E. Hitung modal (HPP):** di formulir produk, pemilik menekan Hitung modal, memilih jenis (beli lalu jual, diolah, paket, karya satuan), mengisi biaya dan jumlah jadi. Kode menghitung modal per satuan dan saran harga jual (untung 20/30/50%, dibulatkan ke atas). Komponen tanpa harga ditandai dan menghalangi tombol Pakai. Pakai modal ini mengisi kolom Harga modal (dan Harga jual) di formulir.

**F. Tanya DAGIRA (rencana):** lihat §9 dan `ARCHITECTURE.md` diagram 3.

## 9. Strategi Otomasi dan AI

Mengacu pada kerangka *From Automation to Agentic AI* (Hacktiv8, 2026): pilih cara paling sederhana dan aman.

| Komponen | Tingkat | Alasan |
|---|---|---|
| Usulan restok, Napas Usaha, Insight, alokasi tabungan, HPP | Rule-based | Input angka terstruktur; hasil harus deterministik, murah, cepat, mudah diuji |
| Scan nota, narasi insight, HPP bahasa sendiri | AI workflow | AI hanya mengekstrak/menyusun bahasa; urutan alur dikendalikan kode |
| Tanya DAGIRA | AI agent | Langkah pengambilan data bergantung pada konteks pertanyaan |

**Guardrails** (rancangan untuk fitur AI): angka dari tool bukan tebakan AI; AI tidak mengarang harga; batas wewenang dikunci di kode (tidak melebihi kas, tidak menyentuh dana terkunci); manusia sebagai pemutus akhir lewat Periksa dulu; masukan OCR divalidasi; hanya data agregat dikirim ke model dan langkah agent dibatasi.

## 10. Dampak dan Indikator Pengukuran

| Indikator | Metode |
|---|---|
| Waktu dan jumlah ketukan transaksi | Pengukuran langsung alur Kasir |
| Pencegahan stok kosong dan kas habis | Simulasi: "beli semua stok menipis" vs usulan sadar-kas |
| Ketepatan ramalan kas | Unit test `napas_usaha_test.dart` dan perbandingan dengan data demo |
| Ketepatan hitung modal (HPP) | Unit test kalkulator (`hitung_modal_test.dart`), termasuk contoh ayam Rp52.500 / 8 = Rp6.563; ~20 kalimat contoh untuk versi AI *(rencana)* |
| Ketepatan Tanya DAGIRA | 15–20 skenario dengan pemetaan tool *(rencana)* |
| Kebergunaan | Wawancara dan uji coba singkat dengan 2–3 pemilik UMKM |
| Kualitas kode | `flutter test` dan `flutter analyze` tanpa error |

## 11. Kebaruan dan Posisi Pasar

1. **Belanja yang sadar uang:** usulan memperhitungkan kas, batas aman, pesanan berjalan, dan dana tabungan terkunci.
2. **Satu jalur dari keputusan hingga penerimaan:** usulan → persetujuan → WhatsApp → centang → stok/kas, tanpa input ulang.
3. **Dana usaha dan alokasi dalam satu hitungan:** pos tabungan langsung memengaruhi pagu belanja.
4. **Napas Usaha:** kas diterjemahkan menjadi "berapa hari bertahan" dan ramalan 14 hari, dengan simulasi restok.
5. **Copilot yang bertindak:** mendeteksi, menyiapkan draf, menunggu konfirmasi satu ketukan.
6. **Penggunaan AI berjenjang yang dapat diaudit** *(rencana)*.

**Posisi:** aplikasi POS umum (mis. Majoo, Moka POS) unggul di kasir lengkap dan QRIS; aplikasi pembukuan (BukuWarung, BukuKas) di utang-piutang; chat commerce di balasan pelanggan. DAGIRA sengaja fokus pada keputusan restok sadar-kas.

> **Catatan kehati-hatian:** klaim kebaruan masih hipotesis. **TODO:** susun tabel pembanding fitur aplikasi kasir UMKM di Play Store sebelum presentasi akhir.

## 12. Nilai Bisnis (hipotesis)

Pencatatan dasar dan kasir ringan gratis sebagai pintu masuk; fitur copilot menjadi nilai tambah berbayar (harga menunggu wawancara). DAGIRA memakai saluran yang sudah akrab (WhatsApp, PDF) tanpa memaksa supplier atau bank memasang aplikasi. **TODO:** wawancara singkat dengan 1 supplier dan 1 petugas koperasi/bank.

## 13. Risiko dan Mitigasi

| Risiko | Mitigasi |
|---|---|
| Data hanya lokal, hilang bila aplikasi dihapus | Disampaikan sebagai batasan; Service siap migrasi cloud |
| API AI belum tentu diizinkan dosen | Konfirmasi dosen; siapkan simulasi respons untuk demo |
| Cakupan terlalu besar untuk satu semester | Prioritas tiga lapis; tuntaskan Lapis 1 dan 2 lebih dulu |
| Akurasi usulan rendah saat data minim | Robot dan ramalan butuh minimal 3 hari data dan menampilkan batasnya |
| Fitur belum diuji di HP asli | Uji di HP fisik sebelum demo; jangan klaim fitur yang belum lolos uji |
| Butuh data historis saat demo | `--dart-define=DEMO=true` menyuntikkan 14 hari penjualan |
| Klaim kebaruan belum terverifikasi | Riset kompetitor di Play Store dan tabel pembanding |

## 14. Rencana Pengembangan

1. **Selesai:** onboarding dan setup, tema, produk bebas, kasir dan salin struk, usulan restok, WhatsApp, checklist, tabungan, penyimpanan lokal, ViewModel per halaman, Insight, Napas Usaha, Hitung modal (HPP), desain baru.
2. **Lapis 1 (wajib), sisa:** screenshot dan hasil `flutter test` untuk README; uji di HP asli; izin Android, nama dan ikon aplikasi.
3. **Lapis 2:** Tanya DAGIRA beserta kasus uji, Rapor Usaha PDF.
4. **Lapis 3 (bila waktu cukup):** HPP bahasa sehari-hari (AI), scan nota, alokasi tabungan otomatis, struk PDF, pengingat kalender.
5. **Ditunda:** scan produk lewat kamera.

**Data identitas yang masih kosong:** nama dan NIM penyusun, kepanjangan DAGIRA, tagline, konfirmasi sasaran pengguna (kios tetap vs pedagang keliling).

## 15. Log Keputusan Teknis

| Keputusan | Alasan | Konsekuensi |
|---|---|---|
| POS ringan, fokus copilot keputusan | Menghindari perang fitur dengan aplikasi kasir mapan | Alur kasir ringkas |
| Penyimpanan lokal dulu, cloud menyusul | Syarat tugas | Semua baca/tulis lewat satu pintu `DagiraService` |
| `shared_preferences` (JSON) | Cukup untuk volume data tugas, tanpa skema database | Mudah diganti di Service |
| Napas Usaha rule-based | Hasil harus deterministik dan teruji | Kalkulator murni `hitungNapas` |
| Belanja stok dihitung terpisah dari pengeluaran rutin | Hindari hitung ganda | Pesanan berjalan dan usulan jadi "belanja terjadwal" |
| Hasil Hitung modal ditulis ke kolom Harga modal produk | Tanpa mengubah model `Produk`; pemilik tetap bisa mengedit sebelum Simpan | Untuk produk diolah/paket/karya, angka itu modal per porsi, bukan harga bahan dari supplier |
| Mode demo `--dart-define=DEMO=true` | Algoritma butuh ≥3 hari riwayat | Data simulasi hanya saat demo |
| Prioritas AI: Tanya DAGIRA (bila hanya satu AI) | Paling berguna dan memenuhi kriteria agentic | Tool lokal terisolasi, batas wewenang di kode |
| Scan produk kamera ditunda | Akurasi visual belum terjamin | Prototipe 15 barang nanti |

## 16. Checklist Dokumen dan Repositori

**README.md**
- [x] Nama aplikasi, tema, alasan
- [x] Tabel pemetaan jenis data
- [x] Penjelasan fitur buatan sendiri
- [ ] Screenshot 4 tab utama dan Beranda sebelum/sesudah centang
- [ ] Output `flutter test` yang lulus
- [x] Hanya mendokumentasikan fitur yang berjalan

**docs/PROJECT.md:** [x] salinan dokumen proyek · [x] status diperbarui

**docs/ARCHITECTURE.md:** [x] diagram lapisan kode · [x] diagram alur keuangan/restok · [x] diagram lapisan AI (rancangan)

## 17. Rencana Pengujian

| Komponen | Metode | Target |
|---|---|---|
| ViewModel (Checklist, Restok, Tabungan, Profil, Napas, Insight, Hitung Modal) | Unit test terisolasi | Semua lulus `flutter test` |
| Kalkulator restok, napas usaha, dan hitung modal | Unit test aturan, batas, dan data kurang | Hitungan sesuai |
| Pesan dan nomor WhatsApp, struk | Unit test | Format benar |
| Alur restok end-to-end | Tes alur (`restok_alur_test.dart`) | Stok, kas, badge konsisten |
| Algoritma usulan restok | Simulasi beberapa hari penjualan | Mencegah kas minus vs beli semua stok menipis |
| Tampilan di HP asli | Uji manual: kasir, restok, WhatsApp, mode gelap, teks besar | Tidak ada teks terpotong |
| Kebergunaan | Wawancara dan uji coba dengan 2–3 pemilik UMKM | Umpan balik alur kasir dan saran restok |