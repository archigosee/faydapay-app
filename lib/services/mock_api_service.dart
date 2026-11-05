import '../demo/demo_data.dart';
import '../models/credit_profile.dart';
import '../models/wallet_transaction.dart';
import 'faydapay_api.dart';

/// In-app mock of faydapay-backend for demo mode.
/// Mirrors the backend's rules: limit = score x 100 ETB, net borrowing
/// power = limit - active cross-bank debt. Payments are a fake "Telebirr"
/// wallet held in memory. NO real money, NO real identity data.
class MockApiService implements FaydaPayApi {
  final Map<String, double> _wallet = {};
  final Map<String, List<WalletTransaction>> _history = {};
  final Map<String, double> _newDebt = {};
  final Set<String> _consentShown = {};
  final Duration latency;

  MockApiService({this.latency = const Duration(milliseconds: 600)});

  /// Fake seeded history per identity (Tigist starts empty to show the
  /// empty state). Balance = sum of seeded amounts.
  static List<WalletTransaction> _seed(String sub) {
    final now = DateTime.now();
    WalletTransaction t(int n, TxType type, double amt, int daysAgo, String d,
            [TxStatus st = TxStatus.completed]) =>
        WalletTransaction(
          id: 'DEMO-TX-${sub.substring(sub.length - 4)}$n',
          type: type,
          amount: amt,
          timestamp: now.subtract(Duration(days: daysAgo, hours: n * 3)),
          description: d,
          status: st,
        );
    switch (sub) {
      case 'fayda_6644_1100':
        return [];
      case 'fayda_7755_3322':
        return [
          t(1, TxType.topUp, 600, 9, 'Top-up from demo bank account'),
          t(2, TxType.airtime, -50, 4, 'Airtime (demo)'),
          t(3, TxType.payment, -1250, 2, 'Rent share (demo)', TxStatus.failed),
        ];
      default:
        return [
          t(1, TxType.topUp, 2500, 12, 'Top-up from demo bank account'),
          t(2, TxType.payment, -845.5, 8, 'Demo Supermarket, Bole'),
          t(3, TxType.airtime, -100, 5, 'Airtime (demo)'),
          t(4, TxType.payment, -320, 1, 'Demo Taxi Co.'),
          t(5, TxType.payment, -60, 0, 'Demo Coffee House', TxStatus.pending),
        ];
    }
  }

  List<WalletTransaction> _hist(String sub) => _history.putIfAbsent(sub, () {
        final h = _seed(sub);
        _wallet[sub] = h
            .where((x) => x.status != TxStatus.failed)
            .fold<double>(0, (a, x) => a + x.amount);
        return h;
      });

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
    final hist = _hist(faydaSub);
    final balance = (_wallet[faydaSub] ?? 0) + amount;
    _wallet[faydaSub] = balance;
    final tx = 'DEMO-TX-${DateTime.now().millisecondsSinceEpoch % 1000000}';
    hist.add(WalletTransaction(
      id: tx,
      type: TxType.loanDisbursement,
      amount: amount,
      timestamp: DateTime.now(),
      description: 'FaydaPay micro-loan via mock Telebirr',
    ));
    return LoanResult(tx, amount, balance);
  }

  @override
  Future<double> getWalletBalance(String faydaSub) async {
    _hist(faydaSub);
    return _wallet[faydaSub] ?? 0;
  }

  @override
  Future<List<WalletTransaction>> getTransactions(String faydaSub) async {
    await Future.delayed(latency);
    return List.unmodifiable(_hist(faydaSub));
  }
}
