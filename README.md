# Manufex

Aplikasi Flutter untuk lantai produksi, gudang, kendali mutu, dan inventory. Operator menghitung unit ke box lewat scan barcode, menyegel box penuh, lalu mencetak label QR ke printer thermal Bluetooth. Peran lain mengelola katalog/BOM, penerimaan gudang, reject/repair, dan stok bahan.

Data operasional disimpan lokal di Hive (local-first) dan disinkronkan ke Supabase saat online. Login lantai memakai akun demo. Portal langganan (web) memakai Google Auth untuk profil perusahaan dan undangan karyawan.

Aplikasi lantai hanya untuk ponsel (Android/iOS). Web membuka portal langganan, bukan floor app.

## Menjalankan

```bash
flutter pub get
flutter run
flutter test
```

SDK Dart: `^3.13.3`. Versi aplikasi: `1.0.0+1`.

## Akun demo (lantai)

| Username | Password | Peran | Home | Workspace |
| --- | --- | --- | --- | --- |
| `operator` | `operator123` | Production operator | `/dashboard` | `/production` |
| `admin` | `admin123` | Admin katalog / BOM | `/dashboard` | `/catalog` |
| `warehouse` | `warehouse123` | Warehouse staff | `/dashboard` | `/warehouse` |
| `quality` | `quality123` | Quality control | `/dashboard` | `/quality` |
| `inventory` | `inventory123` | Inventory | `/dashboard` | `/inventory` |

Kredensial yang salah menampilkan pesan `Invalid username or password.`

## Alur mulai aplikasi

Saat proses dimulai, `main` menjalankan urutan ini sebelum UI tampil:

1. `configureDependencies()` mendaftarkan layanan di GetIt.
2. `HiveService.init()` membuka box lokal.
3. Seed lantai / katalog / inventory dijalankan jika penyimpanan masih kosong.
4. Sync Supabase dimulai saat gateway siap dan perangkat online.
5. `AuthBloc` menerima `AuthStarted` dan mencoba memulihkan sesi.
6. `ManufexApp` menampilkan `MaterialApp.router`.

Router mulai di `/login`. Setelah login, semua peran lantai mendarat di `/dashboard` (tracking produksi), lalu membuka workspace masing-masing lewat CTA atau KPI yang diizinkan peran.

```mermaid
flowchart TD
  start[Aplikasi dibuka] --> deps[Daftarkan dependency]
  deps --> hive[Buka box Hive]
  hive --> seed[Seed jika kosong]
  seed --> restore[Pulihkan sesi]
  restore --> guest{Ada sesi?}
  guest -->|Tidak| login[Halaman login]
  guest -->|Ya| dash[Dashboard tracking]
  login --> auth{Kredensial cocok?}
  auth -->|Tidak| login
  auth -->|Ya| dash
  dash --> work[Workspace sesuai peran]
```

## Autentikasi dan akses

Login memvalidasi username dan password ke daftar akun di `AuthMockDataSource`. Sesi yang berhasil disimpan sebagai token di `FlutterSecureStorage` dan profil di `SharedPreferences`.

Setiap peran hanya boleh membuka dashboard bersama plus workspace-nya sendiri. Path lain dialihkan ke `/unauthorized`. Sub-route di bawah path yang diizinkan ikut diizinkan, misalnya `/production/scan` untuk operator.

| Peran | Path yang diizinkan |
| --- | --- |
| Operator | `/dashboard`, `/production` |
| Staf gudang | `/dashboard`, `/warehouse` |
| Quality control | `/dashboard`, `/quality` |
| Admin | `/dashboard`, `/catalog` |
| Inventory | `/dashboard`, `/inventory` |
| Semua (setelah login) | `/settings`, legal |

Perangkat non-ponsel yang membuka rute lantai dialihkan ke `/mobile-only`.

## Dashboard tracking (`/dashboard`)

Landing bersama setelah login. `ProductionTrackingService` menyusun KPI dari cache lokal:

- batch harian (target vs terproduksi)
- WO aktif / selesai, box terbuka / transit / selesai
- unit diterima gudang, unit reject, antrian repair
- daftar progress WO dan box terbaru

KPI yang relevan dengan peran bisa dibuka ke workspace tersebut. Tombol CTA membuka workspace penuh peran.

Catatan: ringkasan bersifat **per perangkat** (Hive lokal). Angka organisasi mengandalkan sync lantai yang sudah ada, bukan API tracking terpisah.

## Fitur per peran

### Operator — lini produksi (`/production`)

Memilih work order dan kemasan, scan barcode produk terdaftar, mengisi box, menyegel saat penuh, mencetak label thermal, menutup WO saat target tercapai. Detail aturan box/segel tetap di `ProductionFloorService`.

### Admin — katalog & BOM (`/catalog`)

Mengelola produk terdaftar, work order, template label, dan bill of materials. Editor BOM memakai stok/UoM dari inventory lokal.

### Gudang (`/warehouse`)

Penerimaan box transit, outbound, invoice, dan return. Scan QR box untuk menerima atau mengirim.

### Quality control (`/quality`)

Scan unit reject, packing box reject campuran, tahap repair (`waiting` / `repairing` / `repaired`), dan cetak label thermal reject.

### Inventory (`/inventory`)

Stok bahan/barang, satuan ukur, dan kebutuhan material dari formula BOM. Saat ini masih local-first; push/pull Supabase untuk inventory/BOM belum lengkap.

## Portal langganan (web)

Modul `lib/subscription/`: Google sign-in, verifikasi email, profil perusahaan, pembayaran, dan undangan karyawan (termasuk email akses / NIK untuk login lantai). Role portal saat ini `owner` saja — terpisah dari enum peran lantai.

## Sync & backend

- Lokal: Hive (`syncStatus` pending / syncing / synced / failed).
- Remote: Supabase Postgres + RLS floor policies; CRUD sync di `SupabaseCrudSync` untuk WO, kemasan, box, katalog, reject scans (termasuk packing/repair), dll.
- Inventory items / UoM punya tabel schema, tetapi belum ikut push/pull penuh.
- BOM recipes masih Hive-only (belum ada tabel server).

## Printer label

Perangkat Bluetooth `Manufex Printer` (`AppConstants.thermalPrinterName`). Kertas 58 mm ESC/POS. Dipakai lini produksi dan QC reject.

## Rute utama

| Path | Layar |
| --- | --- |
| `/login` | Login lantai |
| `/dashboard` | Tracking produksi (home semua peran) |
| `/production` | Workspace operator |
| `/production/scan` | Kamera scan produksi |
| `/warehouse` | Workspace gudang |
| `/quality` | Workspace QC |
| `/catalog` | Workspace admin |
| `/inventory` | Workspace inventory |
| `/settings` | Pengaturan |
| `/legal/privacy`, `/legal/terms` | Legal |
| `/unauthorized` | Akses ditolak |
| `/mobile-only` | Blokir non-ponsel |

## Arsitektur

Fitur dipisah `domain` / `data` / `presentation`.

- Presentasi: `flutter_bloc` (auth, production, …); dashboard tracking memakai service + Hive watches.
- Navigasi: `go_router` + `redirectForAuth`.
- DI: GetIt (`sl` di `lib/app/di/injection.dart`).
- Auth hasil: `Either` (`dartz`).

## Struktur kode

```
lib/
  main.dart
  app/                 # DI, router, locale, tema
  core/                # Hive, printer, supabase sync, privacy
  features/
    auth/
    dashboard/         # production tracking hub
    catalog/           # produk, reject QC
    production/        # WO, box, scan, label
    warehouse/
    bom/               # inventory + BOM
    settings/
    legal/
  subscription/        # portal web
supabase/
  schema.sql
  functions/
test/
```

## Pengembangan berikutnya

1. Sync inventory / UoM ke Supabase.
2. Tabel + sync bill of materials.
3. Perluas role portal di luar `owner` dan tautkan undangan ke peran lantai.
4. Rollup tracking lintas perangkat (opsional) setelah sync solid.
5. Harden RLS sebelum production.
