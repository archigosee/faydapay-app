import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';
import '../models/credit_profile.dart';
import 'faydapay_api.dart';
import '../models/wallet_transaction.dart';

/// Real HTTP client for the FaydaPay Go backend (used when DEMO_MODE=false).
/// Uses the JWT token stored by AuthService for authenticated requests.
class ApiService implements FaydaPayApi {
  final String _baseUrl = 'http://$kBackendHost:8080/v1';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Fetches the authenticated user's FaydaScore from the Go backend.
  @override
  Future<CreditProfile> getMyScore(String faydaSub) async {
    final token = await _storage.read(key: 'jwt_token');

    final response = await http.get(
      Uri.parse('$_baseUrl/credit/score?sub=$faydaSub'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return CreditProfile.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to fetch FaydaScore: ${response.statusCode}');
    }
  }

  /// [GOLDEN FEATURE 2] CIBA Consent Flow
  /// Polls for pending consent requests (Simulated Push)
  @override
  Future<List<dynamic>> getPendingConsents(String faydaSub) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user/consent/pending?sub=$faydaSub'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) ?? [];
    }
    return [];
  }

  @override
  Future<void> approveConsent(String consentID) async {
    await http.post(
      Uri.parse('$_baseUrl/user/consent/approve'),
      body: jsonEncode({'consent_id': consentID}),
    );
  }

  /// Backend has no deny endpoint yet; denying simply leaves it pending.
  @override
  Future<void> denyConsent(String consentID) async {}

  /// Backend has no user-facing loan route yet (credit.Engine.DisburseLoan is
  /// internal). Validates against net borrowing power and simulates disbursal.
  @override
  Future<LoanResult> requestLoan(String faydaSub, double amount) async {
    final profile = await getMyScore(faydaSub);
    if (amount > profile.netBorrowingPower) {
      throw Exception('Loan exceeds your borrowing power.');
    }
    await Future.delayed(const Duration(seconds: 2));
    return LoanResult('SIM-${DateTime.now().millisecondsSinceEpoch}', amount, amount);
  }

  @override
  Future<double> getWalletBalance(String faydaSub) async => 0;

  /// Backend has no wallet-history route yet.
  @override
  Future<List<WalletTransaction>> getTransactions(String faydaSub) async => [];
}
