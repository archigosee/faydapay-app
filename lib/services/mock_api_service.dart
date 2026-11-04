import '../demo/demo_data.dart';
import '../models/credit_profile.dart';
import 'faydapay_api.dart';

/// In-app mock of faydapay-backend for demo mode.
/// Mirrors the backend's rules: limit = score x 100 ETB, net borrowing
/// power = limit - active cross-bank debt. Payments are a fake "Telebirr"
/// wallet held in memory. NO real money, NO real identity data.
class MockApiService implements FaydaPayApi {
  final Map<String, double> _wallet = {};
  final Map<String, double> _newDebt = {};
  final Set<String> _consentShown = {};
  final Duration latency;

  MockApiService({this.latency = const Duration(milliseconds: 600)});

  DemoIdentity _id(String sub) =>
      demoIdentityBySub(sub) ?? kDemoIdentities.first;

  @override
  Future<CreditProfile> getMyScore(String faydaSub) async {
    await Future.delayed(latency);
    final id = _id(faydaSub);
    final limit = id.score * 100.0;
    final debt = id.existingDebt + (_newDebt[faydaSub] ?? 0);
    final net = limit - debt;
    String rec;
    if (net <= 0) {
      rec = 'OVER_LEVERAGED';
    } else if (id.score >= 650) {
      rec = 'PRIME_BORROWER';
    } else if (id.score >= 500) {
      rec = 'STANDARD_BORROWER';
    } else {
      rec = 'HIGH_RISK';
    }
    return CreditProfile(
      score: id.score,
      limit: limit,
      globalDebt: debt,
      netBorrowingPower: net < 0 ? 0 : net,
      recommendation: rec,
    );
  }

  /// Simulated CIBA push: one bank access request per identity per session.
  @override
  Future<List<dynamic>> getPendingConsents(String faydaSub) async {
    if (_consentShown.contains(faydaSub)) return [];
    _consentShown.add(faydaSub);
    return [
      {
        'id': 'demo-consent-$faydaSub',
        'bank_id': 'Demo Bank (CBE sandbox)',
        'fayda_sub': faydaSub,
        'status': 'PENDING',
      },
    ];
  }

  @override
  Future<void> approveConsent(String consentID) async {
    await Future.delayed(latency);
  }

  @override
  Future<void> denyConsent(String consentID) async {
    await Future.delayed(latency);
  }

  @override
  Future<LoanResult> requestLoan(String faydaSub, double amount) async {
    await Future.delayed(latency * 3);
    final profile = await getMyScore(faydaSub);
    if (amount > profile.netBorrowingPower) {
      throw Exception(
        'Loan of ${amount.toStringAsFixed(0)} ETB exceeds your borrowing '
        'power of ${profile.netBorrowingPower.toStringAsFixed(0)} ETB.',
      );
    }
    _newDebt[faydaSub] = (_newDebt[faydaSub] ?? 0) + amount;
    final balance = (_wallet[faydaSub] ?? 0) + amount;
    _wallet[faydaSub] = balance;
    final tx = 'DEMO-TX-${DateTime.now().millisecondsSinceEpoch % 1000000}';
    return LoanResult(tx, amount, balance);
  }

  @override
  Future<double> getWalletBalance(String faydaSub) async =>
      _wallet[faydaSub] ?? 0;
}
