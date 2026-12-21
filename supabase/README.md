# Supabase Manufex — Runbook Setup & Migrasi

Dokumen ini adalah sumber operasional untuk setup backend Supabase Manufex.
Untuk aturan arsitektur/sync, lihat juga `docs/architecture-rules.md` dan
`.opencode/skills/manufex-verify-release/SKILL.md`.

## Prinsip

- SQL kanonik ada di `supabase/migrations/` dengan nama timestamp berurutan
  (`YYYYMMDDHHMMSS_<name>.sql`) agar urutan apply eksplisit dan kompatibel
  dengan Supabase CLI.
- Jangan jalankan file SQL secara alfabet acak di luar urutan migrasi.
- SQL bersifat **idempotent** (aman di-rerun) kecuali disebut lain; tetap
  terapkan lewat alur migrasi/review normal, bukan copy-paste acak di produksi.
- Akses floor table bersifat **tenant-scoped** (`subscription_account_id`).
  `anon` tidak boleh punya akses baca/tulis ke tabel lantai.
- Jangan pernah menaruh `service_role`/secret key ke client build.

## Prasyarat

- Project Supabase aktif.
- Akses ke SQL Editor / Supabase CLI (untuk apply SQL dan deploy function).
- Env lokal (tidak di-commit):
  - `supabase.env.json` — client app/web (`SUPABASE_URL`, `SUPABASE_ANON_KEY` / publishable key).
  - `resend.env.json` — hanya untuk edge function mailer (jangan dipakai client build).
  - `gemini.env.json` — opsional (AI warehouse search).

Contoh:

```sh
cp supabase.env.example.json supabase.env.json
cp gemini.env.example.json gemini.env.json
```

Periksa keberadaan file, jangan cetak isinya:

```sh
test -f supabase.env.json && echo supabase.env.json:OK
test -f gemini.env.json && echo gemini.env.json:OK
```

## Urutan Apply SQL (wajib)

Terapkan berurutan (sumber kanonik: `supabase/migrations/`):

| Urutan | File | Tujuan | Catatan |
|---:|---|---|---|
| 1 | `supabase/migrations/20251201000001_schema.sql` | Skema dasar (tabel floor/master, extension, baseline) | Fondasi semua file lain. |
| 2 | `supabase/migrations/20251201000002_tenant_rls.sql` | RLS tenant per `subscription_account_id` | Butuh schema. Mendefinisikan `current_subscription_account_id()`. |
| 3 | `supabase/migrations/20251201000003_tenant_role_rls.sql` | Policy tulis berbasis `employees.role` | Jalankan setelah `tenant_rls.sql`. |
| 4 | `supabase/migrations/20251201000004_sync_hardening.sql` | Audit log, guard idempotency/conflict, hardening sync | Jalankan setelah schema + tenant RLS/role RLS. |
| 5 | `supabase/migrations/20251201000005_subscription_lifecycle.sql` | Field/status lifecycle subscription | Idempotent; tambah kolom/constraint lifecycle. |
| 6 | `supabase/migrations/20251201000006_subscription_entitlement.sql` | RPC/check entitlement read-only | Jalankan setelah lifecycle (akses/grace bergantung field lifecycle). |
| 7 | `supabase/migrations/20251201000007_server_time_sync.sql` | `updated_at` server-authoritative untuk tabel floor | Jalankan setelah hardening; pastikan client reconcile `updated_at` server. |

Catatan dependency:

- `20251201000001_schema.sql` dulu.
- `20251201000003_tenant_role_rls.sql` setelah `20251201000002_tenant_rls.sql`.
- `20251201000004_sync_hardening.sql` setelah RLS tenant/role.
- `20251201000006_subscription_entitlement.sql` setelah `20251201000005_subscription_lifecycle.sql`.
- `20251201000007_server_time_sync.sql` terakhir (mengubah kontrak timestamp; client sudah harus siap reconcile).

## Cara Apply

### Opsi A — Supabase SQL Editor (manual/terkontrol)

1. Buka SQL Editor pada project Supabase yang benar.
2. Jalankan isi file sesuai urutan tabel di atas (satu file per langkah).
3. Pastikan tidak ada error sebelum lanjut ke file berikutnya.
4. Simpan bukti apply (tanggal, project, file, operator) di catatan rilis internal.

### Opsi B — Supabase CLI (jika project sudah ter-link)

Gunakan CLI hanya bila sudah terpasang dan project sudah di-link.

```sh
supabase --version
supabase projects list
# supabase link --project-ref <PROJECT_REF>
```

SQL sudah disimpan sebagai migration berurutan di `supabase/migrations/`.
Jika memakai Supabase CLI, apply mengikuti urutan timestamp tersebut (jangan
mengganti nama/urutan file yang sudah pernah diterapkan). Untuk project yang
sudah memiliki state manual, pastikan riwayat migrasi sinkron sebelum
menjalankan `supabase db push`.

### Verifikasi pasca-apply

Jalankan cek berikut di SQL Editor:

```sql
-- 1) RLS aktif pada tabel floor utama
select schemaname, tablename, rowsecurity
from pg_tables
where schemaname = 'public'
  and tablename in (
    'work_orders', 'packaging_types', 'production_boxes',
    'units_of_measure', 'inventory_items', 'bills_of_materials',
    'bom_lines', 'warehouse_receipts', 'warehouse_inbounds'
  )
order by tablename;

-- 2) Policy tenant ada
select tablename, policyname
from pg_policies
where schemaname = 'public'
order by tablename, policyname;

-- 3) Fungsi penting ada
select routine_name
from information_schema.routines
where routine_schema = 'public'
  and routine_name in (
    'current_subscription_account_id',
    'current_employee_role'
  )
order by routine_name;
```

Checklist hasil:

- RLS `true` untuk tabel floor.
- Policy tenant/role terlihat.
- `anon` tidak bisa baca/tulis tabel floor (uji dengan anon key; jangan pakai service role).
- `updated_at` floor table berubah oleh server saat insert/update (sesudah `server_time_sync.sql`).

## Auth / URL Configuration

Portal web: `https://manufex.app` (Cloudflare Pages project `manufex-portal`).

Supabase Auth → URL Configuration:

- Site URL: `https://manufex.app/session`
- Redirect URLs:
  - `https://manufex.app/**`
  - `https://manufex.app/session`
  - `https://<project>.pages.dev/**`

Catatan:

- Google provider perlu Client ID/Secret sesuai project.
- Jangan gunakan secret service role di client.

## Edge Function: `send-app-link`

Path: `supabase/functions/send-app-link/`

Env function (Supabase Secrets / function env):

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY` atau `SUPABASE_PUBLISHABLE_KEY`
- `SUPABASE_SERVICE_ROLE_KEY` atau `SUPABASE_SECRET_KEY`
- `RESEND_API_KEY`
- `RESEND_FROM`
- Opsional: `MANUFEX_APP_URL`, `MANUFEX_PORTAL_URL`

Deploy (hanya jika CLI terpasang & project ter-link):

```sh
supabase functions deploy send-app-link
```

Gejala umum: response `mailer_not_configured` berarti `RESEND_API_KEY`/env mailer belum lengkap.

## Template Email

- `supabase/templates/magic_link.html` — template magic link.

Ubah template melalui dashboard/template flow Supabase yang dipakai project;
catat perubahan di changelog internal.

## Runbook Rilis Singkat

1. Pastikan working tree bersih dari file secret (`git status`).
2. Konfirmasi env example ada; env nyata ada tapi tidak dicetak.
3. Apply SQL sesuai urutan (atau pastikan sudah applied).
4. Verifikasi RLS/policy/fungsi dengan query di atas.
5. Jalankan gate:
   ```sh
   flutter analyze --no-fatal-infos
   flutter test
   ```
6. Build/deploy hanya dengan persetujuan eksplisit:
   ```sh
   flutter build web --release --dart-define-from-file=supabase.env.json
   ./scripts/deploy_cloudflare_pages.sh
   ```
7. Jangan deploy build yang memuat `resend.env.json`.

## Troubleshooting

| Gejala | Penyebab umum | Tindakan |
|---|---|---|
| Aplikasi tanpa backend | build tanpa `supabase.env.json` | build ulang dengan `--dart-define-from-file=supabase.env.json` |
| Data tenant bocor/kosong aneh | RLS/policy belum di-apply urut | apply ulang urutan SQL, cek `pg_policies` |
| Sync conflict/timestamp kacau | `server_time_sync.sql` belum di-apply / client lama | apply `server_time_sync.sql`, pastikan client reconcile `updated_at` |
| `mailer_not_configured` | secret function mailer belum lengkap | set `RESEND_API_KEY`/`RESEND_FROM` di function env |
| Deep link web 404 | `_redirects` SPA belum ikut deploy | pastikan `build/web/_redirects` berisi `/* /index.html 200` |
| Portal deploy gagal awal | token/env kurang | cek `CLOUDFLARE_API_TOKEN` + `supabase.env.json` |

## Batasan yang sengaja

- Folder `supabase/migrations/` adalah sumber kanonik; jangan rename/reorder
  file migrasi yang sudah pernah diterapkan.
- Tambah perubahan schema baru sebagai file migrasi baru (timestamp berikutnya),
  bukan dengan mengedit riwayat migrasi yang sudah dipakai di environment.
- Jangan jalankan SQL destruktif (drop/truncate) untuk "membersihkan" data.
