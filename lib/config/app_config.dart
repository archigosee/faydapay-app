/// Base host for backend API and Fayda ID simulator.
/// - Android emulator: use '10.0.2.2' (emulator's alias to host localhost).
/// - Physical device: use your PC's LAN IP (e.g. from ipconfig).
const String kBackendHost = '10.0.2.2';

/// Demo mode: the app runs fully standalone with fake identities and a mock
/// API / mock payment rail. No backend, no real Fayda data, no real money.
/// Default ON. Build against the real backend with:
///   flutter run --dart-define=DEMO_MODE=false
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: true);

/// Public path of the demo APK on the web deploy.
const String kApkDownloadPath = '/downloads/faydapay-demo.apk';
