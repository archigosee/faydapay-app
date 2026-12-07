# FaydaPay

[![ci](https://github.com/archigosee/faydapay-app/actions/workflows/ci.yml/badge.svg)](https://github.com/archigosee/faydapay-app/actions/workflows/ci.yml)

A Flutter app that turns Ethiopia's Fayda digital ID into a credit profile you carry with you. Sign
in with Fayda, see your FaydaScore and how much you can still borrow across all banks, decide which
bank gets to look at your score, and take a small loan straight to a mobile wallet.

**Try it:** [web demo](https://faydapay-demo.vercel.app) ·
[Android APK](https://faydapay-demo.vercel.app/downloads/faydapay-demo.apk) ·
[releases](https://github.com/archigosee/faydapay-app/releases)

> The public build runs in demo mode: made-up identities, a mock e-KYC step, an in-app mock of the
> API and a mock "Telebirr" payout. No real money moves and no real ID data is used, and every
> screen carries a DEMO ribbon. This is a portfolio project and has nothing to do with NIDP.

The backend lives in [faydapay-backend](https://github.com/archigosee/faydapay-backend) (Go, Postgres,
Vault, a local Fayda OIDC simulator).

## A two-minute walkthrough

1. **Login with Fayda ID** and pick a demo person. Abebe Bikila is a good start.
2. The dashboard shows the score gauge, the credit limit (score × 100 ETB), debt already owed to
   other banks, and what's left to borrow.
3. A few seconds later a bank asks to see your score. Approve or deny it. Nothing is shared until
   you approve.
4. **Apply for 5,000 ETB.** The mock rail pays the wallet, or the loan is declined if it's more than
   you can borrow (Dawit Mulugeta already owes almost his whole limit, so try him).
5. **Wallet & history** lists money in and out with filters and sorting. Tigist Haile starts with an
   empty wallet, which shows the empty state.

## How it's built

- **One interface, two implementations.** Screens only talk to `FaydaPayApi`
  (`lib/services/faydapay_api.dart`). `createApi()` hands back `ApiService` (HTTP to the Go backend)
  or `MockApiService` (in-memory wallet, limits and consent), picked by `--dart-define=DEMO_MODE`.
  That's what lets the same app run as a free static web demo and against the real stack.
- **Real login path.** Outside demo mode the app does the OIDC authorization-code flow with PKCE
  through `flutter_appauth`, against the backend's simulator or eSignet, and keeps tokens in
  `flutter_secure_storage`.
- **Consent.** The dashboard polls for pending bank requests every 5 seconds and shows them as a
  dialog. Polling is a stand-in for push notifications.
- **Money formatting** goes through one function, `formatEtb()`, so amounts read `1,174.50 ETB`
  everywhere instead of whatever `toStringAsFixed` gives.
- Amharic copy on the login screen, Material 3, and plain `StatefulWidget`s. The app is small enough
  that a state-management library would be more code than it saves.

```
lib/config/       app_config.dart: demo flag, backend host
lib/services/     FaydaPayApi, ApiService (HTTP), MockApiService (demo), auth, session
lib/demo/         fake identities (mirror the backend's simulator citizens)
lib/screens/      login, dashboard, wallet
lib/widgets/      credit score gauge
lib/utils/        ETB and date formatting
```

## Run it

```bash
flutter pub get
flutter run -d chrome        # demo mode, no backend needed
flutter test
```

Against the backend (start it with `docker compose up` in faydapay-backend first):

```bash
flutter run --dart-define=DEMO_MODE=false
```

Set `kBackendHost` in `lib/config/app_config.dart`: `10.0.2.2` reaches your machine from the Android
emulator.

## Build and ship

```bash
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
bash scripts/deploy_web.sh    # web build + APK to the Vercel demo
gh release create vX.Y.Z build/app/outputs/flutter-apk/app-release.apk
```

## Not done yet

- iOS is untested; I've only built and run Android and web.
- The wallet history comes from the mock. The backend has no wallet endpoint yet, so with
  `DEMO_MODE=false` the history is empty.
- Web only works in demo mode, because `flutter_appauth` has no web implementation.
