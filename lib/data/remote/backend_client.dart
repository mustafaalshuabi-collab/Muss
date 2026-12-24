import 'dart:convert';

import 'package:http/http.dart' as http;

class BackendException implements Exception {
  const BackendException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
}

class BackendConflictException extends BackendException {
  const BackendConflictException(
    super.message, {
    super.statusCode,
    this.remotePayload,
  });

  final Map<String, Object?>? remotePayload;
}

class BackendNetworkException extends BackendException {
  const BackendNetworkException(super.message);
}

/// PostgREST/Supabase-compatible client. Uses only the authenticated user's JWT
/// and the public anon publishable key; no service-role key or database password
/// can ever be supplied to this client.
class BackendClient {
  BackendClient({
    required String baseUrl,
    required String anonKey,
    http.Client? httpClient,
  }) : _baseUrl = _normalize(baseUrl),
       _anonKey = anonKey,
       _client = httpClient ?? http.Client();

  final String _baseUrl;
  final String _anonKey;
  final http.Client _client;

  String? accessToken;

  static String _normalize(String url) {
    final Uri uri = Uri.parse(url.trim());
    if (uri.scheme != 'https') {
      throw ArgumentError.value(url, 'baseUrl', 'Backend URL must use https');
    }
    return uri.toString().replaceFirst(RegExp(r'/+$'), '');
  }

  bool get isConfigured => _baseUrl.isNotEmpty && _anonKey.isNotEmpty;

  Future<void> upsert({
    required String table,
    required Map<String, Object?> payload,
    required String idempotencyKey,
    String? token,
  }) async {
    final String? jwt = token ?? accessToken;
    if (jwt == null || jwt.isEmpty) {
      throw const BackendException('Authenticated user session is required');
    }
    final Uri uri = Uri.parse('$_baseUrl/rest/v1/$table');
    try {
      final http.Response response = await _client.post(
        uri,
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $jwt',
          'apikey': _anonKey,
          'Prefer': 'return=representation,resolution=merge-duplicates',
          'Idempotency-Key': idempotencyKey,
        },
        body: jsonEncode(payload),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) return;
      if (response.statusCode == 409 || response.statusCode == 412) {
        Map<String, Object?>? remote;
        try {
          final Object? decoded = jsonDecode(response.body);
          if (decoded is List<Object?> &&
              decoded.isNotEmpty &&
              decoded.first is Map<String, Object?>) {
            remote = decoded.first as Map<String, Object?>;
          } else if (decoded is Map<String, Object?>) {
            remote = decoded;
          }
        } catch (_) {}
        throw BackendConflictException(
          'Server rejected outbox event (HTTP ${response.statusCode})',
          statusCode: response.statusCode,
          remotePayload: remote,
        );
      }
      throw BackendException(
        'Backend returned HTTP ${response.statusCode}: ${response.body}',
        statusCode: response.statusCode,
      );
    } on BackendException {
      rethrow;
    } catch (error) {
      throw BackendNetworkException('Network error: $error');
    }
  }

  void close() => _client.close();
}
