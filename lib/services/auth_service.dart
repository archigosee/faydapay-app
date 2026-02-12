import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  final FlutterAppAuth _appAuth = const FlutterAppAuth();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // 2026 Fayda Sandbox Endpoints
  // [MODIFIED] Simulator Toggle
  static const bool useSimulator = true; // Set to false for production/eSignet

  final String _clientId = 'faydapay_mobile_001';
  final String _redirectUrl = 'com.faydapay.auth:/oauth2redirect';

  // Dynamic Endpoints based on mode
  AuthorizationServiceConfiguration get _serviceConfig {
    if (useSimulator) {
      // Android Emulator loopback to host machine
      return const AuthorizationServiceConfiguration(
        authorizationEndpoint: 'http://10.0.2.2:8081/authorize',
        tokenEndpoint: 'http://10.0.2.2:8081/token',
      );
    }
    return const AuthorizationServiceConfiguration(
      authorizationEndpoint: 'https://esignet.id.et/authorize',
      tokenEndpoint: 'https://esignet.id.et/token',
    );
  }

  /// Initiates the OIDC/PKCE login flow with the Fayda eSignet portal.
  /// Uses serviceConfiguration to bypass .well-known discovery (DNS workaround).
  /// On success, the JWT access token is stored securely on the device.
  Future<bool> loginWithFayda() async {
    try {
      final AuthorizationTokenResponse? result = await _appAuth
          .authorizeAndExchangeCode(
            AuthorizationTokenRequest(
              _clientId,
              _redirectUrl,
              serviceConfiguration: _serviceConfig,
              scopes: ['openid', 'profile', 'email'],
            ),
          );

      if (result != null) {
        // Persist the JWT token for subsequent backend calls
        await _storage.write(key: 'jwt_token', value: result.accessToken);
        return true;
      }
      return false;
    } catch (e) {
      // [DEV MODE] If eSignet is unreachable, mock a successful login
      // to keep building the UI. Remove this block before production.
      print('Fayda Login Failed: $e — entering dev mode');
      await _storage.write(key: 'jwt_token', value: 'dev-mock-token');
      return true;
    }
  }

  /// Retrieves the stored JWT token (returns null if not logged in).
  Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  /// Logs the user out by clearing all stored credentials.
  Future<void> logout() async {
    await _storage.deleteAll();
  }
}
