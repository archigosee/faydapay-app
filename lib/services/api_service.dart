import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/credit_profile.dart';

/// Service for communicating with the FaydaPay Go backend.
/// Uses the JWT token stored by AuthService for authenticated requests.
class ApiService {
  // For physical device testing, replace with your machine's local IP
  final String _baseUrl = 'http://10.0.2.2:8080/v1'; // Android emulator → host
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Fetches the authenticated user's FaydaScore from the Go backend.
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
  Future<List<dynamic>> getPendingConsents(String faydaSub) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user/consent/pending?sub=$faydaSub'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  Future<void> approveConsent(String consentID) async {
    await http.post(
      Uri.parse('$_baseUrl/user/consent/approve'),
      body: jsonEncode({'consent_id': consentID}),
    );
  }
}
