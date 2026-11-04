/// Data model mapping the JSON response (RiskProfile) from the Go backend's
/// `/v1/credit/score` endpoint. See faydapay-backend/CLAUDE.md for the contract.
class CreditProfile {
  final int score;
  final double limit;
  final double globalDebt;
  final double netBorrowingPower;
  final String recommendation;

  CreditProfile({
    required this.score,
    required this.limit,
    required this.recommendation,
    this.globalDebt = 0,
    double? netBorrowingPower,
  }) : netBorrowingPower = netBorrowingPower ?? (limit - globalDebt);

  /// Maps backend `risk_tier` to the app's recommendation labels.
  static String _recommendationFrom(Map<String, dynamic> json) {
    if (json['recommendation'] is String) return json['recommendation'];
    switch (json['risk_tier']) {
      case 'PRIME':
        return 'PRIME_BORROWER';
      case 'STANDARD':
        return 'STANDARD_BORROWER';
      case 'OVER_LEVERAGED':
        return 'OVER_LEVERAGED';
      case 'HIGH_RISK':
        return 'HIGH_RISK';
      default:
        return 'INSUFFICIENT_DATA';
    }
  }

  factory CreditProfile.fromJson(Map<String, dynamic> json) {
    final limit =
        ((json['credit_limit_etb'] ?? json['credit_limit']) ?? 0).toDouble();
    final debt = (json['global_debt_total'] ?? 0).toDouble();
    return CreditProfile(
      score: json['fayda_score'] ?? 0,
      limit: limit,
      globalDebt: debt,
      netBorrowingPower: (json['net_borrowing_power'] as num?)?.toDouble(),
      recommendation: _recommendationFrom(json),
    );
  }
}
