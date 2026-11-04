/// FAKE demo identities. Mirrors faydapay-backend/internal/idp/citizens.go.
/// These are fictional people — never put real Fayda IDs here.
class DemoIdentity {
  final String sub;
  final String name;
  final String maskedFin; // fake, display only
  final int score;
  final double existingDebt; // ETB, from mock cross-bank debt registry
  final List<String> debtBanks;

  const DemoIdentity({
    required this.sub,
    required this.name,
    required this.maskedFin,
    required this.score,
    required this.existingDebt,
    this.debtBanks = const [],
  });

  String get tierHint {
    if (score >= 750) return 'Prime';
    if (score >= 500) return 'Standard';
    return 'High risk';
  }
}

const List<DemoIdentity> kDemoIdentities = [
  DemoIdentity(
    sub: 'fayda_8822_9911',
    name: 'Abebe Bikila',
    maskedFin: 'DEMO-••••-9911',
    score: 680,
    existingDebt: 12000,
    debtBanks: ['CBE'],
  ),
  DemoIdentity(
    sub: 'fayda_6644_1100',
    name: 'Tigist Haile',
    maskedFin: 'DEMO-••••-1100',
    score: 820,
    existingDebt: 0,
  ),
  DemoIdentity(
    sub: 'fayda_4433_2211',
    name: 'Selamawit Tesfaye',
    maskedFin: 'DEMO-••••-2211',
    score: 520,
    existingDebt: 30000,
    debtBanks: ['Dashen', 'Awash'],
  ),
  DemoIdentity(
    sub: 'fayda_7755_3322',
    name: 'Dawit Mulugeta',
    maskedFin: 'DEMO-••••-3322',
    score: 350,
    existingDebt: 34000,
    debtBanks: ['CBE'],
  ),
];

DemoIdentity? demoIdentityBySub(String sub) {
  for (final d in kDemoIdentities) {
    if (d.sub == sub) return d;
  }
  return null;
}
