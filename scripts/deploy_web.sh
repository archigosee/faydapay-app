#!/usr/bin/env bash
# Builds the Flutter web demo and deploys it (plus the demo APK) to Vercel
# as a static site. Run from the repo root in Git Bash:
#   bash scripts/deploy_web.sh
# The Vercel-linked folder lives OUTSIDE the repo (../faydapay-web-deploy)
# because flutter clean/build wipes build/web.
set -euo pipefail
export PATH="/c/flutter/bin:$PATH"
OUT="../faydapay-web-deploy"
APK="build/app/outputs/flutter-apk/app-release.apk"

flutter build web --release
mkdir -p "$OUT"
# keep .vercel link, replace everything else
find "$OUT" -mindepth 1 -maxdepth 1 ! -name .vercel -exec rm -rf {} +
cp -r build/web/. "$OUT/"
mkdir -p "$OUT/downloads"
if [ -f "$APK" ]; then
  cp "$APK" "$OUT/downloads/faydapay-demo.apk"
else
  echo "WARNING: $APK not found; run 'flutter build apk --release' first" >&2
fi
cat > "$OUT/vercel.json" <<'JSON'
{
  "headers": [
    {
      "source": "/downloads/(.*)\\.apk",
      "headers": [
        { "key": "Content-Type", "value": "application/vnd.android.package-archive" },
        { "key": "Content-Disposition", "value": "attachment; filename=faydapay-demo.apk" }
      ]
    }
  ]
}
JSON
cd "$OUT"
[ -d .vercel ] || vercel link --yes --project faydapay-demo
vercel --prod --yes
