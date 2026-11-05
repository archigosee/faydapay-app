# FaydaPay (Flutter app)

FaydaPay links Ethiopia's Fayda digital ID (via eSignet OIDC) to a portable credit
profile: a FaydaScore, cross-bank debt check, bank consent requests (CIBA-style) and
instant micro-loans paid to a mobile wallet.

> **Demo build.** By default the app runs in **demo mode**: fictional identities, a
> mock e-KYC step, an in-app mock API and a mock "Telebirr" payment rail. No real money
> moves and no real national-ID data is used. A **DEMO** ribbon is shown on every screen.
> This is a portfolio project and is not affiliated with NIDP.

- Web demo: https://faydapay-demo.vercel.app
- Android APK (demo): https://faydapay-demo.vercel.app/downloads/faydapay-demo.apk

## Demo flow
1. Tap **Login with Fayda ID** and pick a demo identity (e.g. Abebe Bikila, score 680).
2. The dashboard shows the FaydaScore gauge, credit limit (score × 100 ETB),
   cross-bank debt and borrowing power.
3. After a few seconds a demo bank asks for access to your score; approve or deny.
4. Tap **Apply for 5,000 ETB Loan**. The mock rail credits the demo wallet, or declines
   the loan if it exceeds your borrowing power (try Dawit Mulugeta).
5. Tap **Wallet & history**: demo balance, money in/out, and the transaction list with
   filters (All / Money in / Money out / Loans) and sort (Newest / Oldest / Largest).
   Tigist Haile starts with an empty wallet to show the empty state.

## Run locally
```bash
flutter pub get
flutter run -d chrome          # demo mode (default)
flutter test
```

Against the real backend ([faydapay-backend](https://github.com/archigosee/faydapay-backend),
run with Docker in simulator mode):
```bash
flutter run --dart-define=DEMO_MODE=false
```
Set `kBackendHost` in `lib/config/app_config.dart` (10.0.2.2 for the Android emulator).

## Build and deploy
```bash
flutter build apk --release    # build/app/outputs/flutter-apk/app-release.apk
bash scripts/deploy_web.sh     # flutter build web + APK -> Vercel static site
```

## Structure
- `lib/services/faydapay_api.dart`: API interface; `api_service.dart` (HTTP) and
  `mock_api_service.dart` (demo)
- `lib/demo/demo_data.dart`: fake identities
- `lib/screens/`: login, dashboard, wallet (history)
- `lib/utils/format.dart`: ETB amount and date formatting
