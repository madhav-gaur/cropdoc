import 'dart:developer' as developer;

import 'package:cropdoc/services/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthSession {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'cropdoc_access_token';
  static const _expiryKey = 'cropdoc_access_token_expiry';

  static String? accessToken;

  static bool get isAuthenticated => accessToken?.trim().isNotEmpty ?? false;

  static Future<void> restore() async {
    final token = await _storage.read(key: _tokenKey);
    final expiryValue = await _storage.read(key: _expiryKey);
    final expiryMillis = int.tryParse(expiryValue ?? '');
    if (token == null || token.trim().isEmpty || expiryMillis == null) {
      developer.log(
        'No complete saved login session was found.',
        name: 'cropdoc.auth',
      );
      await clear();
      return;
    }

    final expiry = DateTime.fromMillisecondsSinceEpoch(expiryMillis);
    if (!expiry.isAfter(DateTime.now())) {
      developer.log(
        'The saved login session has expired.',
        name: 'cropdoc.auth',
      );
      await clear();
      return;
    }
    accessToken = token;
    developer.log(
      'Restored saved login session; expires at ${expiry.toIso8601String()}.',
      name: 'cropdoc.auth',
    );
  }

  static Future<void> save(String token, DateTime expiry) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(
      key: _expiryKey,
      value: '${expiry.millisecondsSinceEpoch}',
    );
    developer.log(
      'Saved login session; expires at ${expiry.toIso8601String()}.',
      name: 'cropdoc.auth',
    );
  }

  static Future<void> clear() async {
    accessToken = null;
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _expiryKey);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(accessToken: AuthSession.accessToken);
  ref.onDispose(client.close);
  return client;
});

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(apiClientProvider)),
);

class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;

  Future<void> signIn({required String email, required String password}) async {
    final response = await _apiClient.login({
      'email': email.trim(),
      'password': password,
    });
    await _setAccessToken(response);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedFullName = fullName.trim();
    if (normalizedFullName.isEmpty) {
      throw const AuthServiceException('Full name must not be blank.');
    }

    await _apiClient.register({
      'fullName': normalizedFullName,
      'email': email.trim(),
      'password': password,
    });
  }

  Future<Object?> sendOtp({required String email}) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) {
      throw const AuthServiceException('Email must not be blank.');
    }
    return _apiClient.sendOtp({'email': normalizedEmail});
  }

  Future<void> verifyOtp({required String email, required String otp}) async {
    final normalizedEmail = email.trim();
    final normalizedOtp = otp.trim();
    if (normalizedEmail.isEmpty) {
      throw const AuthServiceException('Email must not be blank.');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(normalizedOtp)) {
      throw const AuthServiceException('OTP must be exactly 6 digits.');
    }

    final response = await _apiClient.verifyOtp({
      'email': normalizedEmail,
      'otp': normalizedOtp,
    });

    final sessionPayload = response is Map && response['data'] is Map
        ? response['data'] as Map
        : response;
    final token = sessionPayload is Map ? sessionPayload['accessToken'] : null;
    if (token is! String || token.trim().isEmpty) {
      throw const AuthServiceException(
        'OTP was verified, but the server did not return an access token.',
      );
    }

    await _setAccessToken(sessionPayload);
  }

  Future<void> completeRegistration({
    required String email,
    required String otp,
    String? fullName,
    String? password,
  }) async {
    final normalizedEmail = email.trim();
    final normalizedOtp = otp.trim();
    if (normalizedEmail.isEmpty) {
      throw const AuthServiceException('Email must not be blank.');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(normalizedOtp)) {
      throw const AuthServiceException('OTP must be exactly 6 digits.');
    }

    final response = await _apiClient.verifyOtp({
      'email': normalizedEmail,
      'otp': normalizedOtp,
      if (fullName != null && fullName.trim().isNotEmpty)
        'fullName': fullName.trim(),
    });

    final sessionPayload = response is Map && response['data'] is Map
        ? response['data'] as Map
        : response;
    final token = sessionPayload is Map ? sessionPayload['accessToken'] : null;
    if (token is! String || token.trim().isEmpty) {
      throw const AuthServiceException(
        'OTP was verified, but the server did not return an access token.',
      );
    }

    await _setAccessToken(sessionPayload);

    if (fullName != null && fullName.trim().isNotEmpty) {
      try {
        await _apiClient.updateCurrentUser({'fullName': fullName.trim()});
      } catch (error) {
        developer.log(
          'Could not update profile name after OTP verification.',
          error: error,
          name: 'cropdoc.auth',
        );
      }
    }

    if (password != null && password.isNotEmpty) {
      try {
        await _apiClient.register({
          'fullName': (fullName ?? '').trim(),
          'email': normalizedEmail,
          'password': password,
        });
      } catch (error) {
        developer.log(
          'Register attempt after OTP verification note: $error',
          name: 'cropdoc.auth',
        );
      }
    }
  }

  Future<void> signOut() async {
    await AuthSession.clear();
    _apiClient.accessToken = null;
  }

  Future<void> _setAccessToken(Object? response) async {
    final payload = response is Map && response['data'] is Map
        ? response['data'] as Map
        : response;
    final tokenValue = payload is Map ? payload['accessToken'] : null;
    if (tokenValue is! String || tokenValue.trim().isEmpty) {
      throw const AuthServiceException(
        'The server response did not include an access token.',
      );
    }
    final expiryValue = payload is Map ? payload['expiresInSeconds'] : null;
    final expirySeconds = expiryValue is num
        ? expiryValue.toInt()
        : const Duration(hours: 1).inSeconds;
    await AuthSession.save(
      tokenValue.trim(),
      DateTime.now().add(Duration(seconds: expirySeconds)),
    );
    AuthSession.accessToken = tokenValue.trim();
    _apiClient.accessToken = tokenValue.trim();
  }
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RegistrationData {
  const RegistrationData({
    required this.email,
    required this.fullName,
    required this.password,
  });

  final String email;
  final String fullName;
  final String password;
}
