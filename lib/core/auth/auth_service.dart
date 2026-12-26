import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_models.dart';

class AuthController extends ChangeNotifier {
  static const _kAccessTokenKey = 'bawabet_mobile_access_token';
  static const _kRefreshTokenKey = 'bawabet_mobile_refresh_token';

  // Relative `/api/v1` works automatically on Web PWA (same origin as Go Fiber server).
  // For future Android/iOS builds, override via `--dart-define=API_BASE=https://...`
  static const String apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: '/api/v1',
  );

  bool _initializing = true;
  bool _submitting = false;
  String? _accessToken;
  String? _refreshToken;
  AuthUser? _user;
  AuthCapabilities? _capabilities;

  bool get isInitializing => _initializing;
  bool get isSubmitting => _submitting;
  bool get isAuthenticated => _user != null && (_accessToken?.isNotEmpty ?? false);
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  AuthUser? get user => _user;
  AuthCapabilities? get capabilities => _capabilities;

  bool hasPermission(String code) {
    if (_capabilities?.isSuperAdmin == true) return true;
    return _capabilities?.permissions.contains(code) ?? false;
  }

  Uri _uri(String path) => Uri.parse('$apiBase$path');

  Future<void> bootstrapSession() async {
    _initializing = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedAccess = prefs.getString(_kAccessTokenKey);
      final savedRefresh = prefs.getString(_kRefreshTokenKey);

      if (savedAccess == null || savedAccess.isEmpty) {
        return;
      }

      _accessToken = savedAccess;
      _refreshToken = savedRefresh;

      final meOk = await _fetchMe(savedAccess);
      if (!meOk && savedRefresh != null && savedRefresh.isNotEmpty) {
        final refreshed = await _refreshSession(savedRefresh);
        if (!refreshed) {
          await _clearLocalTokens();
        }
      } else if (!meOk) {
        await _clearLocalTokens();
      }
    } catch (_) {
      await _clearLocalTokens();
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<bool> _fetchMe(String token) async {
    try {
      final res = await http
          .get(
            _uri('/auth/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (body['user'] is! Map<String, dynamic>) return false;
      _user = AuthUser.fromJson(body['user'] as Map<String, dynamic>);
      _capabilities = AuthCapabilities.fromJson(
        body['capabilities'] as Map<String, dynamic>?,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _refreshSession(String refreshToken) async {
    try {
      final res = await http
          .post(
            _uri('/auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final tokens = body['tokens'] as Map<String, dynamic>?;
      final newAccess = (tokens?['access_token'] ?? '').toString();
      final newRefresh = (tokens?['refresh_token'] ?? '').toString();
      if (newAccess.isEmpty || body['user'] is! Map<String, dynamic>) return false;

      await _saveTokens(newAccess, newRefresh);
      _user = AuthUser.fromJson(body['user'] as Map<String, dynamic>);
      _capabilities = AuthCapabilities.fromJson(
        body['capabilities'] as Map<String, dynamic>?,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> login(String username, String password) async {
    _submitting = true;
    notifyListeners();
    try {
      final res = await http
          .post(
            _uri('/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {}

      if (res.statusCode != 200) {
        return (body['error'] ?? 'اسم المستخدم أو كلمة المرور غير صحيحة').toString();
      }

      final tokens = body['tokens'] as Map<String, dynamic>?;
      final access = (tokens?['access_token'] ?? '').toString();
      final refresh = (tokens?['refresh_token'] ?? '').toString();
      if (access.isEmpty || body['user'] is! Map<String, dynamic>) {
        return 'استجابة غير مكتملة من السيرفر';
      }

      await _saveTokens(access, refresh);
      _user = AuthUser.fromJson(body['user'] as Map<String, dynamic>);
      _capabilities = AuthCapabilities.fromJson(
        body['capabilities'] as Map<String, dynamic>?,
      );
      notifyListeners();
      return null;
    } catch (_) {
      return 'تعذر الاتصال بالسيرفر، يرجى التحقق من الشبكة والمحاولة مرة أخرى';
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final token = _accessToken;
    await _clearLocalTokens();
    _user = null;
    _capabilities = null;
    notifyListeners();

    if (token != null && token.isNotEmpty) {
      try {
        await http
            .post(
              _uri('/auth/logout'),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        // Ignore network errors on logout; local session is already cleared
      }
    }
  }

  Future<void> _saveTokens(String access, String refresh) async {
    _accessToken = access;
    _refreshToken = refresh;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessTokenKey, access);
    if (refresh.isNotEmpty) {
      await prefs.setString(_kRefreshTokenKey, refresh);
    }
  }

  Future<void> _clearLocalTokens() async {
    _accessToken = null;
    _refreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessTokenKey);
    await prefs.remove(_kRefreshTokenKey);
  }
}
