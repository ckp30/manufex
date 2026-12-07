#!/usr/bin/env bash
# Deploy the Manufex subscription portal (Flutter web) to Cloudflare Pages.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_NAME="${CLOUDFLARE_PAGES_PROJECT:-manufex-portal}"
BRANCH="${CLOUDFLARE_PAGES_BRANCH:-production}"

cd "$ROOT"

if [[ ! -f supabase.env.json ]]; then
  echo "Missing supabase.env.json (SUPABASE_URL + SUPABASE_ANON_KEY)." >&2
  exit 1
fi

if [[ -z "${CLOUDFLARE_API_TOKEN:-}" ]]; then
  echo "Set CLOUDFLARE_API_TOKEN (Pages edit + Account read)." >&2
  echo "https://developers.cloudflare.com/fundamentals/api/get-started/create-token/" >&2
  exit 1
fi

flutter build web --release --dart-define-from-file=supabase.env.json  --pwa-strategy=none --dart-define-from-file=gemini.env.json --no-wasm-dry-run

if [[ ! -f build/web/_redirects ]]; then
  echo "/*    /index.html   200" > build/web/_redirects
fi

 env -u CLOUDFLARE_API_TOKEN -u CF_API_TOKEN npx --yes wrangler@4 pages deploy build/web \
  --project-name="$PROJECT_NAME" \
  --branch="$BRANCH" \
  --commit-dirty=true

echo
echo "Next: Pages → Custom domains → add manufex.app (CNAME flattening)."
echo "Supabase Redirect URLs: https://manufex.app/** and https://manufex.app/session"
