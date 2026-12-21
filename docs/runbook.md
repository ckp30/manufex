# Runbook Operasional Manufex

Dokumen ini untuk setup, rilis, dan troubleshooting operasional.
Aturan domain/sync tetap mengacu ke `docs/architecture-rules.md`.

## 1) Setup Lokal (env)

File env lokal **jangan di-commit** (sudah di-ignore oleh `.gitignore`, termasuk `*.env.json`).

| File | Wajib | Kegunaan | Catatan |
|---|---:|---|---|
| `supabase.env.json` | Ya (untuk backend) | `SUPABASE_URL`, `SUPABASE_ANON_KEY` (publishable) untuk app/web | Copy dari `supabase.env.example.json`. Jangan pakai service/secret key. |
| `gemini.env.json` | Opsional | AI warehouse search (`GEMINI_API_KEY`, `GEMINI_MODEL`) | Copy dari `gemini.env.example.json`. |
| `resend.env.json` | Hanya edge function mailer | `RESEND_API_KEY` | **Jangan** dipakai client build. |
| `android/key.properties` | Untuk rilis Play | Signing Android release | Copy dari `android/key.properties.example`; simpan keystore aman. |
| `web/cloudflare.env` / `CLOUDFLARE_API_TOKEN` | Untuk deploy portal | Deploy Cloudflare Pages | Jangan commit token. |

Siapkan env (cek keberadaan saja, jangan cetak isi):

```sh
cp supabase.env.example.json supabase.env.json
cp gemini.env.example.json gemini.env.json
test -f supabase.env.json && echo supabase.env.json:OK
test -f gemini.env.json && echo gemini.env.json:OK
```

## 2) Setup Supabase (urutan SQL)

Sumber kanonik: `supabase/migrations/` (timestamp-ordered). Runbook SQL detail: `supabase/README.md`.

Terapkan berurutan (jangan alfabet acak, jangan skip dependency):

1. `supabase/migrations/20251201000001_schema.sql` — skema dasar.
2. `supabase/migrations/20251201000002_tenant_rls.sql` — RLS tenant (`subscription_account_id`).
3. `supabase/migrations/20251201000003_tenant_role_rls.sql` — policy tulis berbasis role.
4. `supabase/migrations/20251201000004_sync_hardening.sql` — audit/idempotency/conflict hardening.
5. `supabase/migrations/20251201000005_subscription_lifecycle.sql` — lifecycle subscription.
6. `supabase/migrations/20251201000006_subscription_entitlement.sql` — RPC entitlement read-only.
7. `supabase/migrations/20251201000007_server_time_sync.sql` — `updated_at` server-authoritative.

Catatan:
- Semua SQL idempotent (aman di-rerun), tapi tetap lewat alur review/migrasi normal.
- `tenant_role_rls.sql` setelah `tenant_rls.sql`; `sync_hardening.sql` setelah RLS; `server_time_sync.sql` terakhir.
- Untuk project yang sudah punya state manual, sinkronkan riwayat migrasi sebelum `supabase db push`.

Verifikasi minimum pasca-apply (SQL Editor):

```sql
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
  and tablename in ('work_orders','production_boxes','warehouse_receipts','warehouse_inbounds')
order by tablename;

select tablename, policyname
from pg_policies
where schemaname = 'public'
order by tablename, policyname;
```

Pastikan: RLS aktif, policy tenant/role ada, dan `anon` tidak bisa baca/tulis tabel floor.

## 3) Auth / Konfigurasi Portal

- Portal: `https://manufex.app` (Cloudflare Pages `manufex-portal`).
- Supabase Auth URL Configuration:
  - Site URL: `https://manufex.app/session`
  - Redirect URLs: `https://manufex.app/**`, `https://manufex.app/session`, `https://<project>.pages.dev/**`
- Edge function mailer: `supabase/functions/send-app-link` butuh secret function (`SUPABASE_*`, `RESEND_API_KEY`, `RESEND_FROM`, opsional `MANUFEX_APP_URL`/`MANUFEX_PORTAL_URL`). Jika response `mailer_not_configured`, cek secret function.

## 4) Gate Verifikasi (sebelum rilis)

Jalankan dari root repo:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --no-fatal-infos
flutter test
```

CI (`.github/workflows/ci.yml`) juga menjalankan cek migrasi Supabase, coverage (`coverage/lcov.info`), build debug Android, serta build release (AAB/web/iOS compile-check) pada push/manual.

## 5) Rilis

### Android

```sh
flutter build apk --release --dart-define-from-file=supabase.env.json
flutter build appbundle --release --dart-define-from-file=supabase.env.json
```

- `android/key.properties` wajib untuk AAB yang valid di Play (tanpa itu Gradle fallback ke debug signing).
- Tambahkan `--dart-define-from-file=gemini.env.json` hanya jika AI search ikut dirilis.
- Jangan set `MANUFEX_ALLOW_MOCK_AUTH=true` untuk rilis.

### iOS

```sh
flutter build ios --release --dart-define-from-file=supabase.env.json
```

- Signing dilakukan lokal via Xcode (CI hanya compile-check `--no-codesign`).
- Pastikan Privacy manifest/strings tetap konsisten (`ios/Runner/PrivacyInfo.xcprivacy`, `Info.plist`).

### Web Portal (Cloudflare Pages)

```sh
./scripts/deploy_cloudflare_pages.sh
```

- Butuh `supabase.env.json` dan `CLOUDFLARE_API_TOKEN`.
- Script membangun web release, memastikan `build/web/_redirects` (`/* /index.html 200`), lalu deploy.
- Deploy hanya dengan persetujuan eksplisit. Jangan upload build yang memuat `resend.env.json`.

### Supabase (schema/function)

- SQL: apply sesuai urutan di bagian 2.
- Deploy function (jika CLI ter-link): `supabase functions deploy send-app-link`.
- Jangan expose `service_role`/secret key ke client.

## 6) Troubleshooting

| Gejala | Penyebab umum | Tindakan |
|---|---|---|
| App/web tanpa backend | Build tanpa `supabase.env.json` (`SUPABASE_URL/ANON_KEY` kosong) | Build ulang dengan `--dart-define-from-file=supabase.env.json`; cek file ada (jangan cetak isi). |
| Login NIK gagal / tenant kosong | SQL tenant/RLS belum di-apply urut, atau mapping employee/auth belum benar | Apply urutan SQL 1-4; cek `employees.subscription_account_id`, `employees.auth_user_id`, policy RLS, dan klaim JWT. |
| Data tenant bocor / tidak terlihat | RLS/policy belum aktif atau salah urutan | Cek `pg_tables.rowsecurity` dan `pg_policies`; pastikan `tenant_rls.sql` lalu `tenant_role_rls.sql` sudah applied. |
| Sync conflict / timestamp kacau antar device | `server_time_sync.sql` belum di-apply atau client lama belum reconcile `updated_at` server | Apply `20251201000007_server_time_sync.sql`; pastikan client pakai build terbaru; cek audit/sync health. |
| Data lokal hilang setelah sync | Perilaku normal yang salah: baca remote kosong menimpa lokal | Jangan hapus lokal saat remote kosong/pendek; investigasi merge logic (`SupabaseCrudSync` / service terkait) dan log. |
| `mailer_not_configured` | Secret function mailer belum lengkap | Set `RESEND_API_KEY`/`RESEND_FROM` (dan SUPABASE_* sesuai kebutuhan) di env function, redeploy function. |
| Play reject upload | AAB debug-signed | Sediakan `android/key.properties` + keystore valid, build ulang AAB release. |
| Deep link web 404 di Cloudflare | `_redirects` SPA hilang | Pastikan `build/web/_redirects` berisi `/* /index.html 200`; jalankan script deploy. |
| Rilis gagal karena secret bocor di working tree | File env/key ikut ter-stage | `git status` bersih dari secret; pastikan `.gitignore` menutup `*.env.json`, `.opencode/`, `web/cloudflare.env`, key material. |
