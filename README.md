# Manufex

Aplikasi Flutter untuk lini produksi dan gudang. Operator menghitung unit ke dalam box lewat pemindaian barcode, menyegel box yang penuh, lalu mencetak label QR ke printer thermal Bluetooth. Admin mengelola katalog produk yang boleh dihitung. Staf gudang masuk ke area penerimaan yang datanya sudah disiapkan di penyimpanan lokal.

Semua data operasional tersimpan di perangkat (Hive). Login memakai akun demo; belum ada server backend.

## Menjalankan

```bash
flutter pub get
flutter run
flutter test
```

SDK Dart: `^3.13.3`. Versi aplikasi: `1.0.0+1`.

## Akun demo

| Username | Password | Peran | Halaman awal |
| --- | --- | --- | --- |
| `operator` | `operator123` | Production operator | `/production` |
| `admin` | `admin123` | Admin | `/catalog` |
| `warehouse` | `warehouse123` | Warehouse staff | `/warehouse` |

Kredensial yang salah menampilkan pesan `Invalid username or password.`

## Alur mulai aplikasi

Saat proses dimulai, `main` menjalankan urutan ini sebelum UI tampil:

1. `configureDependencies()` mendaftarkan layanan di GetIt (preferensi, penyimpanan aman, Hive, katalog, lini produksi, printer, autentikasi, router).
2. `HiveService.init()` membuka lima box lokal.
3. `ProductionFloorSeed.applyIfEmpty()` mengisi work order, kemasan, dan box contoh hanya jika box work order masih kosong.
4. `CatalogSeed.applyIfEmpty()` mengisi produk contoh hanya jika katalog masih kosong.
5. `AuthBloc` menerima `AuthStarted` dan mencoba memulihkan sesi.
6. `ManufexApp` menampilkan `MaterialApp.router` dengan tema gelap dan `GoRouter`.

Router mulai di `/login`. Redirect berjalan setiap kali status autentikasi berubah.

```mermaid
flowchart TD
  start[Aplikasi dibuka] --> deps[Daftarkan dependency]
  deps --> hive[Buka box Hive]
  hive --> seedFloor[Seed lini produksi jika kosong]
  seedFloor --> seedCatalog[Seed katalog jika kosong]
  seedCatalog --> restore[Pulihkan sesi]
  restore --> guest{Ada sesi?}
  guest -->|Tidak| login[Halaman login]
  guest -->|Ya| home[Halaman sesuai peran]
  login --> auth{Kredensial cocok?}
  auth -->|Tidak| login
  auth -->|Ya| home
```

## Autentikasi dan akses

Login memvalidasi username dan password ke daftar akun di `AuthMockDataSource` (jeda sekitar 350 ms). Sesi yang berhasil disimpan dalam dua tempat:

- token `manufex_<uuid>` di `FlutterSecureStorage` (Android memakai encrypted shared preferences)
- profil (`id`, `name`, `username`, `role`) di `SharedPreferences`

Pemulihan sesi membutuhkan token dan profil sekaligus. Salah satu hilang membuat sesi dibersihkan dan pengguna kembali ke login. Logout menghapus keduanya.

Setiap peran hanya boleh membuka areanya sendiri. Path lain dialihkan ke `/unauthorized`, yang menyediakan tombol kembali ke halaman peran tersebut. Sub-route di bawah path yang diizinkan ikut diizinkan, misalnya `/production/scan` untuk operator.

| Peran | Path yang diizinkan |
| --- | --- |
| Operator | `/production` dan turunannya |
| Staf gudang | `/warehouse` |
| Admin | `/catalog` |

Selama status autentikasi masih `AuthInitial` atau `AuthLoading`, router tidak mengalihkan halaman. Avatar di app bar membuka lembar profil (nama, username, peran) dan tombol logout.

## Alur operator — lini produksi

Halaman `/production` adalah dashboard lantai. `ProductionPrintListener` memicu `ProductionStarted` saat pertama kali dibuka, lalu `ProductionFloorService.load()` menyusun snapshot.

### Memilih pekerjaan

Dua dropdown di bagian atas:

- **Work order** — daftar diurutkan menurut nomor WO. Jika operator belum memilih, sistem memakai WO berstatus `in_progress`. Jika tidak ada, WO pertama menurut nomor.
- **Packaging** — memakai kemasan yang tersimpan di WO, atau kemasan pertama menurut nama jika WO belum punya kemasan yang valid.

Memilih kemasan lain membuang box kosong (`In-Production`, isi 0) milik WO yang sama pada kemasan lama, lalu memastikan ada satu box terbuka untuk kemasan baru. Target WO yang sudah terpenuhi tidak membuka box baru.

### Dashboard

- status printer: `Manufex Printer connected` atau `offline`, plus tombol Bluetooth di app bar untuk menyambungkan ulang (dan membuka layar Bluetooth sistem jika adapter mati)
- kartu **Target**: jumlah terproduksi dibanding `targetQuantity`, plus persentase
- kartu **Scan counting**: isi box terbuka dibanding kapasitas, nomor box, dan nama kemasan
- kartu **Product on going**: nama produk, nomor WO, kemasan, progress bar, dan status box
- **Box history**: semua box WO itu, terbaru di atas, dengan jumlah, status, dan waktu pembaruan
- tombol **Scan product** aktif hanya jika masih ada box terbuka, WO belum mencapai target, dan isi box belum penuh

Jika target sudah tercapai, kartu berjalan menampilkan `Batch complete` dan tombol scan nonaktif.

### Memindai produk

Tombol scan membuka `/production/scan` (kamera `mobile_scanner`). Reticle memandu posisi barcode. Senter bisa dinyalakan jika perangkat mendukungnya.

Satu barcode yang terbaca:

1. UI mengabaikan kode yang sama dalam 800 ms.
2. `ProductionBloc` mengabaikan scan berikutnya selama 1,8 detik (cooldown).
3. Barcode dicocokkan ke katalog. Hanya produk `isRegistered == true` yang dihitung.
4. Barcode tidak terdaftar menampilkan `Barang tidak terdaftar`, getaran kuat, dan **tidak** menambah isi box.
5. Barcode terdaftar menambah **1 unit** pada box terbuka, apa pun produk katalognya. Nama produk di dashboard tetap mengikuti work order, bukan nama barcode.
6. Scan yang diterima memainkan bunyi singkat (nada 1800 Hz di Android lewat channel `com.manufex.manufex/scan_beep`) dan getaran ringan.

Layar scan menampilkan `isi/kapasitas`, progress bar, dan nomor box. Operator menutup kamera untuk kembali ke dashboard.

### Siklus box

```mermaid
flowchart TD
  open[Box baru dibuka: In-Production, isi 0] --> scan[Barcode terdaftar: isi + 1]
  scan --> full{Isi sama dengan kapasitas?}
  full -->|Belum| scan
  full -->|Ya| seal[Status jadi In-Transit, QR disegel]
  seal --> print[Cetak label thermal]
  print --> target{Total WO sudah mencapai target?}
  target -->|Belum| next[Buka box berikutnya di isi 0]
  next --> scan
  target -->|Sudah| close[Work order ditutup, tidak ada box baru]
```

Aturan di `ProductionFloorService`:

- Box baru mendapat nomor `B-001`, `B-002`, dan seterusnya per work order. Urutan diambil dari nomor tertinggi yang sudah ada, lalu ditambah satu.
- Selama box belum penuh, `uniqueCode` dan `qrData` berisi placeholder `OPEN-<id box>`. Kode ini belum dicetak.
- Saat `contentCounter` menyentuh `maxCapacity`, box disegel:
  - status `In-Transit`
  - `inTransitAt` diisi waktu segel
  - payload QR: `WO_ID-BOX_NO-TIMESTAMP` (timestamp UTC dalam milidetik), contoh `wo-1042-B-001-1728633600000`
  - `syncStatus` kembali ke `pending`
- Label dikirim ke printer. Snackbar sukses berbentuk `Box B-00N printed · WO-xxxx · qty N`. Kegagalan cetak menampilkan pesan error. Satu `boxId` hanya dikirim sekali per sesi listener.
- Jika total isi semua box WO masih di bawah target, box berikutnya langsung dibuka di isi 0.
- WO berstatus `open` berubah menjadi `in_progress` pada unit pertama.
- Saat jumlah terproduksi mencapai `targetQuantity`, WO menjadi `closed`. Pesan jika scan masih masuk: `Work order target is already met.`
- Isi box tidak boleh melewati kapasitas atau menjadi negatif.

Status box:

| Status | Arti | Warna di UI |
| --- | --- | --- |
| `In-Production` | Box sedang diisi | amber |
| `In-Transit` | Box penuh, label sudah dibuat, siap dikirim ke gudang | mint |
| `Completed` | Penerimaan gudang selesai (metode `markCompleted` ada; layar gudang belum memanggilnya) | indigo |

Status work order: `open`, `in_progress`, `closed`.

## Alur admin — katalog

Halaman `/catalog` (`AdminPage`) adalah rumah admin. Admin membuat dan mengubah produk: nama, barcode, dan sakelar **Registered**.

- Nama dan barcode wajib diisi (spasi di ujung dibuang).
- Barcode harus unik. Duplikat menolak simpan dengan `That barcode is already used.`
- Produk **Registered**: scan barcode itu menambah 1 unit di lini produksi.
- Produk **Not registered**: scan ditolak dengan `Barang tidak terdaftar`.
- Daftar diurutkan menurut nama. Kartu atas menghitung jumlah terdaftar dan tidak terdaftar.
- Perubahan langsung ditulis ke Hive dan dipakai pemindaian berikutnya. `ProductionBloc` membaca `CatalogService.isRegisteredBarcode` pada saat scan.

## Alur gudang

Halaman `/warehouse` saat ini menampilkan placeholder: penerimaan barang dan pembaruan stok belum punya UI.

Model dan penyimpanan lokal sudah ada. `WarehouseInbound` mencatat:

- `productionBoxId` — box produksi yang diterima
- `expectedQuantity` dan `receivedQuantity`
- `variance` = diterima dikurangi diharapkan
- `varianceReason` — wajib diisi jika jumlah berbeda; penyimpanan menolak catatan selisih tanpa alasan

`ProductionBoxLocalService` juga menyediakan `markInTransit` dan `markCompleted` untuk memindahkan status box. Alur lini produksi menyegel box ke `In-Transit` lewat jalur segelnya sendiri, bukan lewat `markInTransit`.

## Printer label

Printer yang dikenali adalah perangkat Bluetooth bernama `Manufex Printer` (`AppConstants.thermalPrinterName`). Jika `thermalPrinterAddress` diisi, pencocokan memakai alamat BLE itu.

- Sekitar 1 detik setelah dashboard siap, aplikasi mencoba sambung tanpa membuka layar Bluetooth sistem, supaya sesi debug tidak putus.
- Tombol Bluetooth di app bar meminta izin dan, jika adapter mati, membuka layar pengaktifan Bluetooth.
- Koneksi memakai printer yang sudah ter-pair (`getPrinters` tipe Bluetooth).
- Kertas 58 mm, ESC/POS. Isi label: judul `MANUFEX` / `PRODUCTION BOX`, nomor WO, nomor box, jumlah, QR payload, dan teks payload yang sama.
- Antrean cetak berurutan. Setiap label dicoba sampai dua kali.

Izin Android: kamera, internet, serta Bluetooth (`BLUETOOTH_CONNECT`, `BLUETOOTH_SCAN` dengan `neverForLocation`). Izin Bluetooth klasik dan lokasi dibatasi sampai API 30. Fitur perangkat Bluetooth tidak wajib, supaya aplikasi tetap bisa dipasang di perangkat tanpa radio Bluetooth.

## Data lokal

Hive disimpan di subdirektori `manufex`.

| Box Hive | Isi |
| --- | --- |
| `work_orders` | Work order |
| `packaging_types` | Jenis kemasan dan kapasitas |
| `production_boxes` | Box produksi |
| `warehouse_inbounds` | Penerimaan gudang |
| `catalog_products` | Produk katalog |

Setiap catatan operasional membawa `syncStatus`: `pending`, `syncing`, `synced`, atau `failed`. Perubahan isi box, segel, dan perubahan status WO mengembalikan status ke `pending` dan mengosongkan `lastSyncedAt`. `HiveLocalService.pendingSync()` mengumpulkan catatan `pending` atau `failed`. Model juga punya `toSyncJson()`, tetapi belum ada klien yang mendorong data ke server. `ConnectivityService` terdaftar di dependency injection dan belum dipakai alur layar.

### Data contoh (hanya saat penyimpanan kosong)

Work order dan kemasan:

| ID | Nomor / kode | Produk atau nama | Target atau kapasitas | Status awal |
| --- | --- | --- | --- | --- |
| `wo-1042` | `WO-1042` | Aluminum Housing | 54 unit, kemasan Carton 18 | `in_progress` |
| `wo-1048` | `WO-1048` | Control Board | 36 unit, kemasan Crate 12 | `open` |
| `pkg-carton` | `CTN-18` | Carton 18 | 18 | — |
| `pkg-crate` | `CRT-12` | Crate 12 | 12 | — |

Box awal untuk `WO-1042`:

- `B-001` — 18/18, `In-Transit` (sudah disegel)
- `B-002` — 12/18, `In-Production` (box yang sedang diisi)

Katalog awal:

| Produk | Barcode | Terdaftar |
| --- | --- | --- |
| Aluminum Housing | `8901234567890` | ya |
| Control Board | `8901234567891` | ya |
| Spare Gasket | `8901234567892` | tidak |

Seed tidak menimpa data yang sudah ada. Menghapus data aplikasi (atau box Hive) membuat seed berjalan lagi pada peluncuran berikutnya.

## Arsitektur

Fitur dipisah menjadi `domain`, `data`, dan `presentation`.

- **Presentasi** memakai `flutter_bloc`. `AuthBloc` menangani login, logout, dan pemulihan sesi. `ProductionBloc` memegang snapshot lantai, scan, dan status printer.
- **Navigasi** memakai `go_router`. Guard ada di `redirectForAuth`.
- **Dependency injection** memakai GetIt (`sl` di `lib/app/di/injection.dart`).
- **Hasil operasi auth** memakai `Either` dari `dartz` (`Failure` di kiri, nilai di kanan).
- **Penyimpanan lantai** lewat layanan Hive, bukan repository terpisah. `ProductionFloorService` adalah tempat aturan box, target, dan segel.

Rute:

| Path | Layar |
| --- | --- |
| `/login` | Login |
| `/production` | Dashboard lini produksi |
| `/production/scan` | Kamera pemindai |
| `/warehouse` | Penerimaan gudang (placeholder) |
| `/catalog` | Admin katalog |
| `/unauthorized` | Akses ditolak |

`/production` dan `/production/scan` berada di dalam `ShellRoute` yang menyediakan `ProductionBloc` dan `ProductionPrintListener`.

## Struktur kode

```
lib/
  main.dart                 # urutan mulai
  app/                      # DI, router, tema
  core/
    database/               # Hive
    printer/                # Bluetooth ESC/POS
    storage/                # token dan cache sesi
    network/                # connectivity (belum dipakai layar)
    sync/                   # SyncStatus
  features/
    auth/                   # login, peran, profil
    catalog/                # produk dan status terdaftar
    production/             # WO, kemasan, box, scan, dashboard
    warehouse/              # model penerimaan (UI masih placeholder)
test/
  production_box_test.dart
  production_floor_test.dart
  production_dashboard_test.dart
  widget_test.dart
```
