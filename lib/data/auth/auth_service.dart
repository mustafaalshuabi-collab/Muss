import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:muss/data/remote/backend_client.dart';
import 'package:muss/domain/entities/organization.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
    this.expiresIn = 3600,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
  final int expiresIn;
}

/// Supabase Auth REST client using only the public anon key. User tokens are
/// stored in platform secure storage (Android Keystore / iOS Keychain).
class AuthService {
  AuthService({
    required String baseUrl,
    required String anonKey,
    http.Client? httpClient,
    FlutterSecureStorage? secureStorage,
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _anonKey = anonKey,
       _client = httpClient ?? http.Client(),
       _storage = secureStorage ?? const FlutterSecureStorage();

  final String _baseUrl;
  final String _anonKey;
  final http.Client _client;
  final FlutterSecureStorage _storage;

  static const String _accessKey = 'muss_access_token';
  static const String _refreshKey = 'muss_refresh_token';
  static const String _userKey = 'muss_user_id';
  static const String _emailKey = 'muss_email';

  Future<AuthSession> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final Uri uri = Uri.parse('$_baseUrl/auth/v1/token?grant_type=password');
    final http.Response response = await _client.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'apikey': _anonKey,
      },
      body: jsonEncode(<String, String>{
        'email': email.trim(),
        'password': password,
      }),
    );
    if (response.statusCode != 200) {
      throw BackendException(
        'Sign-in failed (HTTP ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    final Map<String, Object?> body =
        jsonDecode(response.body) as Map<String, Object?>;
    final Map<String, Object?> user =
        body['user'] as Map<String, Object?>? ?? <String, Object?>{};
    final AuthSession session = AuthSession(
      accessToken: body['access_token'] as String? ?? '',
      refreshToken: body['refresh_token'] as String? ?? '',
      userId: user['id'] as String? ?? '',
      email: user['email'] as String? ?? email.trim(),
      expiresIn: (body['expires_in'] as num?)?.toInt() ?? 3600,
    );
    await saveSession(session);
    return session;
  }

  Future<void> saveSession(AuthSession session) async {
    await _storage.write(key: _accessKey, value: session.accessToken);
    await _storage.write(key: _refreshKey, value: session.refreshToken);
    await _storage.write(key: _userKey, value: session.userId);
    await _storage.write(key: _emailKey, value: session.email);
  }

  Future<AuthSession?> restoreSession() async {
    final String? token = await _storage.read(key: _accessKey);
    if (token == null || token.isEmpty) return null;
    return AuthSession(
      accessToken: token,
      refreshToken: await _storage.read(key: _refreshKey) ?? '',
      userId: await _storage.read(key: _userKey) ?? '',
      email: await _storage.read(key: _emailKey) ?? '',
    );
  }

  Future<void> signOut() async {
    try {
      await _client.post(
        Uri.parse('$_baseUrl/auth/v1/logout'),
        headers: <String, String>{'apikey': _anonKey},
      );
    } catch (_) {
      // Offline sign-out must still clear locally stored credentials.
    }
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _userKey);
    await _storage.delete(key: _emailKey);
  }

  Future<AppUser?> currentAppUser(String organizationId) async {
    final AuthSession? session = await restoreSession();
    if (session == null) return null;
    return AppUser(
      id: session.userId,
      organizationId: organizationId,
      email: session.email,
      displayName: session.email.split('@').first,
      role: AppRole.admin,
    );
  }
}
