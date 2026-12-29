import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../providers/app_providers.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  bool get isForbidden => statusCode == 403;
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Centralized authenticated HTTP client for all Bawabet Al-Basrah Mobile APIs.
/// Automatically injects JWT Bearer token, retries once on 401 via token refresh,
/// and surfaces structured Arabic/English errors including 403 RBAC denials.
class ApiClient {
  final Ref _ref;
  const ApiClient(this._ref);

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final base = AuthNotifier.apiBase.replaceAll(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$normalizedPath');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    final token = _ref.read(authProvider).accessToken;
    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      if (jsonBody) 'Content-Type': 'application/json',
    };
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await _sendWithRetry(
      () => http
          .get(_buildUri(path, query), headers: _headers())
          .timeout(const Duration(seconds: 30)),
    );
    return _decodeJsonResponse(res);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final res = await _sendWithRetry(
      () => http
          .post(
            _buildUri(path),
            headers: _headers(jsonBody: true),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 20)),
    );
    return _decodeJsonResponse(res);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final res = await _sendWithRetry(
      () => http
          .patch(
            _buildUri(path),
            headers: _headers(jsonBody: true),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 20)),
    );
    return _decodeJsonResponse(res);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final res = await _sendWithRetry(
      () => http
          .delete(_buildUri(path), headers: _headers())
          .timeout(const Duration(seconds: 20)),
    );
    return _decodeJsonResponse(res);
  }

  Future<Uint8List> getBytes(String path) async {
    final res = await _sendWithRetry(
      () => http
          .get(_buildUri(path), headers: _headers())
          .timeout(const Duration(seconds: 30)),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.bodyBytes;
    }
    throw _extractError(res);
  }

  Future<http.Response> _sendWithRetry(
    Future<http.Response> Function() requestFn,
  ) async {
    var res = await requestFn();
    if (res.statusCode == 401) {
      final refreshed =
          await _ref.read(authProvider.notifier).refreshAfterUnauthorized();
      if (refreshed) {
        res = await requestFn();
      }
    }
    return res;
  }

  Map<String, dynamic> _decodeJsonResponse(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.bodyBytes.isEmpty) return {};
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded};
    }
    throw _extractError(res);
  }

  ApiException _extractError(http.Response res) {
    String msg = 'حدث خطأ في الاتصال (${res.statusCode})';
    if (res.statusCode == 403) {
      msg = 'ليس لديك صلاحية للوصول إلى هذا القسم';
    }
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      if (body is Map<String, dynamic> && body['error'] != null) {
        msg = body['error'].toString();
      }
    } catch (_) {}
    return ApiException(res.statusCode, msg);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref));
