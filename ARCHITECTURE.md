# Arsitektur DAGIRA

Tiga diagram di bawah ditulis dalam sintaks Mermaid dan tampil langsung di GitHub.

## 1. Lapisan kode

Alur ketergantungan satu arah: **View → ViewModel → Repository → Service**. **Domain** (model imutabel dan kalkulator murni) dipakai oleh semua lapisan, dan tidak bergantung pada apa pun. Semua Service dan Repository didaftarkan sekali di `config/dependencies.dart` memakai `MultiProvider`.

```mermaid
flowchart TD
    DI["config/dependencies.dart<br/>MultiProvider"]

    subgraph UI["Lapisan UI"]
        V["View (Screen)<br/>ListenableBuilder"]
        VM["ViewModel (ChangeNotifier)<br/>isLoading, error, load()"]
    end

    subgraph DATA["Lapisan Data"]
        R["Repository (ChangeNotifier)<br/>sumber kebenaran per entitas"]
        S["DagiraService<br/>satu-satunya pintu penyimpanan"]
        P[("shared_preferences<br/>JSON lokal di perangkat")]
    end

    D["Domain<br/>model imutabel + kalkulator murni<br/>RestockCalculator, hitungNapas, bangunInsight"]

    DI -. "context.read()" .-> V
    DI -. "daftarkan" .-> R
    DI -. "daftarkan" .-> S
    V -- "ketukan pengguna" --> VM
    VM -- "panggil metode" --> R
    R -- "notifyListeners" --> VM
    VM -- "notifyListeners" --> V
    R -- "ambil / simpan (Future)" --> S
    S --> P
    VM --> D
    R --> D
    S --> D
```

| Lapisan | Tanggung jawab | Contoh berkas |
|---|---|---|
| View | Menampilkan state, menerima interaksi | `home_screen.dart`, `restok_screen.dart` |
| ViewModel | Menyimpan state UI (`isLoading`, `error`, `load()`) | `home_view_model.dart`, `restok_view_model.dart`, `insight_view_model.dart` |
| Repository | Sumber kebenaran satu entitas, menyiarkan perubahan | `produk_repository.dart`, `pesanan_repository.dart`, `insight_repository.dart` |
| Service | Satu-satunya akses penyimpanan; migrasi cloud cukup mengubah berkas ini | `dagira_service.dart` |
| Domain | Model dan aturan bisnis murni, mudah diuji | `produk.dart`, `restock_calculator.dart`, `napas_usaha.dart`, `insight_builder.dart` |

## 2. Alur data keuangan, tabungan, dan restok

Inti keputusan DAGIRA: usulan belanja dibatasi oleh **kas yang boleh dipakai**, yaitu kas setelah dikurangi dana yang sudah dialokasikan.

```mermaid
flowchart TD
    K["Kasir: penjualan disimpan"] -->|"saldo bertambah"| KEU["KeuanganRepository"]
    K -->|"stok berkurang"| PRD["ProdukRepository"]
    K -->|"hitung ulang"| ROBOT["RestokRepository<br/>RestockCalculator"]

    TAB["TabunganRepository<br/>dana terkunci per pos"] -->|"kurangi"| BATAS
    KEU -->|"saldo"| BATAS["Kas yang boleh dipakai belanja<br/>= saldo<br/>- pesanan terencana<br/>- batas aman<br/>- dana tabungan terkunci"]

    BATAS -->|"batas atas usulan"| ROBOT
    PRD -->|"stok, waktu tunggu"| ROBOT
    KEU -->|"kecepatan jual 7 hari"| ROBOT

    ROBOT -->|"usulan restok"| PMK{"Pemilik<br/>Periksa dulu"}
    PMK -->|"Tolak + alasan"| TAHAN["Ditahan beberapa hari"]
    PMK -->|"Setujui"| PSN["PesananRepository<br/>pesanan masuk checklist"]
    PSN -->|"transaksi terencana"| KEU
    PSN --> WA["Pesan WhatsApp ke supplier<br/>terisi otomatis"]

    PSN -->|"centang: barang tiba"| TERIMA["Penerimaan barang"]
    TERIMA -->|"stok bertambah"| PRD
    TERIMA -->|"uang keluar tercatat"| KEU
    TERIMA -->|"badge Restok berkurang"| BADGE["Badge tab Restok"]

    KEU -->|"riwayat 14 hari"| NAPAS["NapasRepository<br/>hitungNapas"]
    PSN -->|"belanja berjalan"| NAPAS
    ROBOT -.->|"simulasi: usulan disetujui"| NAPAS
    NAPAS --> RAM["Napas usaha + ramalan kas 14 hari"]
    NAPAS -->|"status kritis / waspada"| INS["InsightRepository<br/>peringatan"]
```

Ringkasan aturan:

1. **Penjualan**: menambah saldo, mengurangi stok, lalu robot menghitung ulang.
2. **Batas belanja**: kas tersedia dikurangi dana tabungan terkunci, pesanan terencana, dan batas aman.
3. **Penerimaan pesanan**: mencentang menambah stok, mengubah transaksi terencana menjadi uang keluar nyata, dan mengurangi badge tab Restok.

## 3. Lapisan AI dan batas wewenang (rancangan)

> **Status:** ini **rancangan** untuk Tanya DAGIRA (Lapis 2) dan fitur AI Lapis 3. Belum diimplementasikan. Yang sudah berjalan dan **bukan AI**: usulan restok, napas usaha, ramalan kas, dan Insight (semuanya rule-based, deterministik).

Prinsip: **AI hanya membaca dan menyusun draf. Angka berasal dari tool kode. Perubahan data hanya terjadi setelah pemilik menyetujui.**

```mermaid
flowchart TD
    Q["Pertanyaan pemilik<br/>mis. hari ini aku beli apa?"] --> AG["Agent (model AI)<br/>jumlah langkah dibatasi"]

    subgraph TOOLS["Tool lokal (kode aplikasi)"]
        T1["ringkas kas"]
        T2["stok kritis"]
        T3["usulan restok"]
        T4["target tabungan"]
        T5["buat draf pesanan"]
    end

    AG <-->|"panggil tool, terima hasil"| TOOLS
    TOOLS -->|"baca data agregat"| REPO["Repository<br/>data lokal"]

    T5 --> GUARD{"Guardrail di kode<br/>tidak melebihi kas tersedia<br/>tidak menyentuh dana tabungan terkunci<br/>validasi format dan rentang angka"}
    GUARD -->|"gagal"| TOLAK["Ditolak, AI diberi alasan"]
    GUARD -->|"lolos"| DRAF["Draf tervalidasi"]

    AG --> JAWAB["Jawaban + jejak langkah tool<br/>ditampilkan transparan"]
    DRAF --> PD["Layar Periksa dulu"]
    PD --> OWNER{"Persetujuan pemilik"}
    OWNER -->|"Setujui"| REPO2["Repository menyimpan perubahan"]
    OWNER -->|"Batal"| BATAL["Tidak ada perubahan data"]
```

Pengaman sistem:

| Guardrail | Cara di kode |
|---|---|
| Angka dari tool, bukan tebakan AI | AI dilarang menghitung; tool menyertakan batasan data ("penjualan baru 4 hari") |
| AI tidak mengarang harga | Bahan tanpa harga dikosongkan dan ditandai; konversi dan hitungan dilakukan kode |
| Batas wewenang dikunci | Tool draf pesanan tidak bisa melampaui kas tersedia atau dana tabungan terkunci, apa pun isi perintah |
| Manusia pemutus akhir | Perubahan data hanya lewat layar Periksa dulu |
| Masukan tak tepercaya divalidasi | Hasil OCR/vision nota divalidasi format, rentang, dan kecocokan produk sebelum jadi draf |
| Privasi dan batas langkah | Hanya data agregat dikirim ke model; jumlah langkah agent dibatasi |