# Manufex

![Manufex — visual repo](docs/manufex-repo-visual.svg)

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

## Login lantai (produksi)

Login memakai **NIK karyawan** + kata sandi dari email undangan Studio (Supabase Auth). Role workspace mengikuti `employees.role` (`operator`, `warehouse_staff`, `quality_control`, `admin`, `inventory`, `sales`, `ppic`).

### Data dummy trial SOP

Pada install baru (belum ada seed suppress), `SopTrialSeed` mengisi data lokal untuk trial-and-error:

- Packaging `12 pcs` + Mix Box
- WO: `WO-TRIAL-001` (released), `002` (in progress), `003` (pending planning), `004` (closed)
- Box: open / In-Transit (QC) / QC-Passed / Locked
- SO: pending, confirmed, delayed + buyer Acme / Nusantara
- PR, pick list, lokasi rak, issue/downtime/scrap sample
- Inventory + BOM aktif `Aluminum Housing` (stok bahan sengaja kurang untuk uji MRP)

Hapus app data / clear storage untuk mengulang seed. Flag `manufex_suppress_demo_seed` menonaktifkan seed.

### Demo NIK (debug / mock)

Di **debug build**, jika NIK tidak ada di Supabase, app menerima akun demo lokal (NIK numerik + sandi bersama):

| NIK | Peran | Kata sandi |
| --- | --- | --- |
| `1001` | Operator | `manufex123` |
| `1002` | Admin | `manufex123` |
| `1003` | Quality control | `manufex123` |
| `1004` | Warehouse | `manufex123` |
| `1005` | Inventory | `manufex123` |
| `1006` | Sales | `manufex123` |
| `1007` | PPIC | `manufex123` |

Release build menolak mock kecuali dijalankan dengan:

```bash
flutter run --dart-define=MANUFEX_ALLOW_MOCK_AUTH=true
```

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

Login memvalidasi NIK ke Supabase (`employee_login_by_nik` + password). Sesi JWT dipakai sync tenant; profil lokal disimpan di `FlutterSecureStorage` / `SharedPreferences`. Saat ganti perusahaan atau logout, cache Hive lantai di-wipe agar data tenant tidak tercampur di perangkat.

Setiap peran hanya boleh membuka dashboard bersama plus workspace-nya sendiri. Path lain dialihkan ke `/unauthorized`. Sub-route di bawah path yang diizinkan ikut diizinkan, misalnya `/production/scan` untuk operator.

| Peran | Path yang diizinkan |
| --- | --- |
| Operator | `/dashboard`, `/production` |
| Staf gudang | `/dashboard`, `/warehouse` |
| Quality control | `/dashboard`, `/quality` |
| Admin | `/dashboard`, `/catalog` |
| Inventory | `/dashboard`, `/inventory` |
| Sales | `/dashboard`, `/sales` |
| PPIC | `/dashboard`, `/ppic` |
| Semua (setelah login) | `/settings`, legal |

Perangkat non-ponsel yang membuka rute lantai dialihkan ke `/mobile-only`.

## Dashboard tracking (`/dashboard`)

Landing bersama setelah login. `ProductionTrackingService` menyusun KPI dari cache lokal:

- batch harian (target vs terproduksi)
- WO aktif / selesai, box terbuka / transit / selesai
- unit diterima gudang, unit reject, antrian repair
- daftar progress WO dan box terbaru

KPI yang relevan dengan peran bisa dibuka ke workspace tersebut. Tombol CTA membuka workspace penuh peran.

Catatan: dashboard memakai snapshot **tenant remote** saat online (builder yang sama dengan Studio Analisis), dengan fallback Hive saat offline.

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

Stok bahan/barang, satuan ukur, dan kebutuhan material dari formula BOM. Units, inventory items, dan resep BOM ikut sync Supabase.

## Portal langganan (web)

Modul `lib/subscription/`: Google sign-in, verifikasi email, profil perusahaan, pembayaran, dan undangan karyawan (termasuk email akses / NIK untuk login lantai). Role portal: `owner`, `admin` (perusahaan/karyawan), `billing` (paket/pembayaran) — terpisah dari enum peran lantai.

### Deploy ke Cloudflare Pages

Portal web di-host di apex `https://manufex.app` (path `/session` untuk create/reset password Auth).

1. Build artifact:

```bash
flutter build web --release --dart-define-from-file=supabase.env.json
```

2. `web/_redirects` (`/* → /index.html` status 200) ikut tersalin ke `build/web` agar deep link SPA (`/session`) tidak 404.

3. Deploy ke Pages (project `manufex-portal`):

```bash
export CLOUDFLARE_API_TOKEN=...   # Pages Edit + Account Read
./scripts/deploy_cloudflare_pages.sh
```

Atau upload `build/web` / `build/manufex-portal-web.zip` lewat dashboard Pages → Direct Upload.

4. Custom domain: `manufex.app` → CNAME ke `*.pages.dev` (CNAME flattening + Proxied). Opsional `www`.

5. Supabase Auth → URL Configuration:
   - Site URL: `https://manufex.app/session`
   - Redirect URLs: `https://manufex.app/**`, `https://manufex.app/session`, dan `https://<project>.pages.dev/**` untuk uji.

## Sync & backend

- Lokal: Hive (`syncStatus` pending / syncing / synced / failed).
- Remote: Supabase Postgres dengan **tenant RLS** per `subscription_account_id`. Sync lantai hanya jalan setelah login NIK (JWT + `claim_employee_auth`); `anon` tidak lagi bisa baca/tulis tabel lantai. Setiap upsert di-stamp dengan account karyawan lewat `current_subscription_account_id()`.
- CRUD sync di `SupabaseCrudSync` untuk WO, kemasan, box, katalog, reject scans (termasuk packing/repair), units of measure (seed per-tenant), inventory items, dan bills of materials (lines sebagai jsonb).
- Schema & urutan apply: lihat `supabase/README.md` (runbook). Migrasi kanonik ada di `supabase/migrations/` (berurutan): `20251201000001_schema.sql` s.d. `20251201000007_server_time_sync.sql`.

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
  README.md                      # runbook setup + urutan apply SQL
  schema.sql
  tenant_rls.sql
  tenant_role_rls.sql
  sync_hardening.sql
  subscription_lifecycle.sql
  subscription_entitlement.sql
  server_time_sync.sql
  functions/send-app-link/       # edge function undangan app link
  templates/magic_link.html
  functions/
test/
```

## Operasi

- CI: `.github/workflows/ci.yml` (format/analyze/test + coverage, cek migrasi Supabase, build debug Android, build release AAB/web/iOS compile-check pada push/manual).
- Runbook operasional (setup env/SQL, rilis, troubleshooting): `docs/runbook.md`.
- Deploy portal: `./scripts/deploy_cloudflare_pages.sh` (butuh `CLOUDFLARE_API_TOKEN`).
- Setelah secret/service_role pernah di-reveal di dashboard, rotasi kunci di Supabase.
