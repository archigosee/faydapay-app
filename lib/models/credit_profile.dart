/// Data model mapping the JSON response from the Go backend's
/// `/v1/credit/score` endpoint.
class CreditProfile {
  final int score;
  final double limit;
  final String recommendation;

  CreditProfile({
    required this.score,
    required this.limit,
    required this.recommendation,
  });

  factory CreditProfile.fromJson(Map<String, dynamic> json) {
    return CreditProfile(
      score: json['fayda_score'] ?? 0,
      limit: (json['credit_limit'] ?? 0).toDouble(),
      recommendation: json['recommendation'] ?? 'INSUFFICIENT_DATA',
    );
  }
}
