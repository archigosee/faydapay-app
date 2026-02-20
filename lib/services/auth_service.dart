import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

class AuthService {
  final FlutterAppAuth _appAuth = const FlutterAppAuth();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Toggle: set to false when pointing at the real eSignet production endpoint
  static const bool useSimulator = true;

  final String _clientId = 'faydapay_mobile_001';
  final String _redirectUrl = 'com.faydapay.auth:/oauth2redirect';

  // Dynamic endpoints based on mode
  AuthorizationServiceConfiguration get _serviceConfig {
    if (useSimulator) {
      return AuthorizationServiceConfiguration(
        authorizationEndpoint: 'http://$kBackendHost:8081/authorize',
        tokenEndpoint: 'http://$kBackendHost:8081/token',
      );
    }
    // Production: uses eSignet OIDC discovery automatically via flutter_appauth
    return const AuthorizationServiceConfiguration(
      authorizationEndpoint: 'https://esignet.id.et/authorize',
      tokenEndpoint: 'https://esignet.id.et/token',
    );
  }

  /// Initiates the OIDC/PKCE login flow with the Fayda eSignet portal.
  /// Uses serviceConfiguration to bypass .well-known discovery in dev (DNS workaround).
  /// On success, the access token AND fayda_sub are stored securely on the device.
  ///
  /// Returns true on success. Throws an [AuthException] on failure — the caller
  /// is responsible for showing the error to the user.
  Future<bool> loginWithFayda() async {
    final AuthorizationTokenResponse result = await _appAuth
        .authorizeAndExchangeCode(
          AuthorizationTokenRequest(
            _clientId,
            _redirectUrl,
            serviceConfiguration: _serviceConfig,
            scopes: ['openid', 'profile', 'email'],
          ),
        );

    // Store the access token
    await _storage.write(key: 'jwt_token', value: result.accessToken);

    // Extract and store the fayda_sub from the ID token (pairwise pseudonym)
    // so the dashboard can pass it to /v1/credit/score without an extra round-trip.
    final sub = _extractSub(result.idToken);
    if (sub != null) {
      await _storage.write(key: 'fayda_sub', value: sub);
      if (kDebugMode) debugPrint('[AuthService] Authenticated sub: $sub');
    }

    return true;
  }

  /// Retrieves the stored JWT access token (returns null if not logged in).
  Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  /// Retrieves the stored fayda_sub (OIDC pairwise subject identifier).
  Future<String?> getFaydaSub() async {
    return await _storage.read(key: 'fayda_sub');
  }

  /// Logs the user out by clearing all stored credentials.
  Future<void> logout() async {
    await _storage.deleteAll();
  }

  /// Decodes the ID token payload (base64url) to extract the `sub` claim.
  /// Does NOT verify the signature — the backend (Go) does that.
  String? _extractSub(String? idToken) {
    if (idToken == null) return null;
    try {
      final parts = idToken.split('.');
      if (parts.length != 3) return null;
      // base64url decode the payload (add padding if needed)
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final claims = jsonDecode(decoded) as Map<String, dynamic>;
      return claims['sub'] as String?;
    } catch (e) {
      if (kDebugMode) debugPrint('[AuthService] Failed to extract sub: $e');
      return null;
    }
  }
}
