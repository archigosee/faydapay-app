# FaydaPay App — CLAUDE.md

## 1. What it is
- Flutter app: Fayda (Ethiopia national ID) login via eSignet OIDC/PKCE → FaydaScore gauge,
  cross-bank debt, CIBA-style bank consent prompts, 5,000 ETB micro-loan to (mock) Telebirr.
- Demo MVP goal: standalone demo (no backend) on web (Vercel) + downloadable Android APK,
  fake identities, mock e-KYC + mock payments, visible DEMO ribbon.
- SAFETY: never real money or real ID data. Demo identities only (`lib/demo/demo_data.dart`).
- Backend API contract: see `../faydapay-backend/CLAUDE.md` §5.

## 2. Stack
- Flutter 3.38.9 / Dart 3.10.8 (C:\flutter\bin), Material 3
- flutter_appauth 7 (OIDC), flutter_secure_storage 9, http, syncfusion_flutter_gauges, url_launcher

## 3. Commands (Git Bash; prefix `export PATH="/c/flutter/bin:$PATH"`)
- Install: `flutter pub get`
- Dev: `flutter run -d chrome` (demo) / `--dart-define=DEMO_MODE=false` (real backend)
- Analyze/test: `flutter analyze` ; `flutter test`
- Web build: `flutter build web --release`
- APK: `flutter build apk --release` → build/app/outputs/flutter-apk/app-release.apk (~7 min)
- Deploy web + APK: `bash scripts/deploy_web.sh` (syncs to ../faydapay-web-deploy, Vercel project faydapay-demo)
- Release: `gh release create vX.Y.Z build/app/outputs/flutter-apk/app-release.apk`

## 4. Key paths
- `lib/main.dart` — MaterialApp + DEMO Banner (builder)
- `lib/config/app_config.dart` — kBackendHost, kDemoMode (dart-define DEMO_MODE, default true), kApkDownloadPath
- `lib/services/faydapay_api.dart` — FaydaPayApi interface + `createApi()` factory, LoanResult
- `lib/services/api_service.dart` — HTTP impl (real backend)
- `lib/services/mock_api_service.dart` — demo impl (in-memory wallet, limits, consent)
- `lib/services/auth_service.dart` — real OIDC (simulator :8081 or esignet.id.et)
- `lib/services/session.dart` — static current sub/name
- `lib/demo/demo_data.dart` — fake identities (mirror backend idp/citizens.go)
- `lib/screens/login_screen.dart` — login; demo identity picker; web "Download Android APK"
- `lib/screens/dashboard_screen.dart` — gauge, summary card, consent polling, loan flow
- `lib/widgets/credit_score_gauge.dart` — radial gauge; recommendation labels
- `scripts/deploy_web.sh` — web deploy

## 5. Architecture / data
- Screens call `createApi()` (mock in demo, HTTP otherwise). No state lib; StatefulWidgets.
- CreditProfile.fromJson reads backend RiskProfile (`credit_limit_etb`, `risk_tier`, ...)
  and maps risk_tier → PRIME_BORROWER / STANDARD_BORROWER / HIGH_RISK / OVER_LEVERAGED.
- Mock rules: limit = score×100; borrowing power = limit − debt; loan > power → declined.
- Consent: dashboard polls every 5 s; mock returns one request per identity per session.

## 6. Conventions
- Colors: primary 0xFF1A4A8E, success 0xFF2ECC71, bg 0xFFF4F7F6. Amharic strings inline in login.
- Errors: exceptions → dialog / error view with Retry. Guard setState with `mounted`.
- Demo-only copy behind `kDemoMode`; never claim NIDP affiliation in demo builds.

## 7. MVP checklist
- [x] Demo mode: fake identities, mock e-KYC, mock API + payment rail, DEMO ribbon
- [x] Tests (widget + mock API) pass; analyze clean
- [x] README with demo flow + run/build/deploy
- [ ] Android release APK builds (`flutter build apk --release`)
- [ ] Web demo deployed to Vercel with APK at /downloads/faydapay-demo.apk
- [ ] GitHub release with APK attached
- [ ] Transaction history / wallet screen polish (optional)

## 8. Gotchas
- Windows needs Developer Mode (symlinks) for plugin builds; web/test work without it.
- Android SDK licenses not all accepted (`flutter doctor --android-licenses`, Kaleab must accept).
- flutter_appauth has no web impl; web only works in demo mode.
- Generated plugin registrant files (linux/macos/windows) change on pub get; commit them.

## 9. Last updated
- 2026-11-04: first CLAUDE.md; added demo mode, mock API, tests, README, deploy script.
