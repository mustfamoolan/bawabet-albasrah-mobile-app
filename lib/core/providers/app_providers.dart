import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/auth_models.dart';
import '../cache/local_cache_store.dart';
import '../pwa/pwa_install_bridge.dart';
import '../realtime/sse_transport.dart';
import '../utils/formatters.dart';

// ---------------------------------------------------------------------------
// 1. Local SWR Cache Store
// ---------------------------------------------------------------------------
final cacheStoreProvider = Provider<LocalCacheStore>((ref) {
  return LocalCacheStore();
});

// ---------------------------------------------------------------------------
// 2. App Settings (Theme Light/Dark + Language AR/EN)
// ---------------------------------------------------------------------------
class AppSettingsState {
  final ThemeMode themeMode;
  final String lang;

  const AppSettingsState({this.themeMode = ThemeMode.light, this.lang = 'ar'});

  bool get isDark => themeMode == ThemeMode.dark;
  bool get isAr => lang == 'ar';
  TextDirection get textDirection =>
      isAr ? TextDirection.rtl : TextDirection.ltr;

  AppSettingsState copyWith({ThemeMode? themeMode, String? lang}) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      lang: lang ?? this.lang,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _kThemeKey = 'bawabet_mobile_theme_mode';
  static const _kLangKey = 'bawabet_mobile_lang';

  @override
  AppSettingsState build() {
    Future.microtask(_load);
    return const AppSettingsState();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_kThemeKey);
      final savedLang = prefs.getString(_kLangKey);
      state = AppSettingsState(
        themeMode: savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light,
        lang: (savedLang == 'en' || savedLang == 'ar') ? savedLang! : 'ar',
      );
    } catch (_) {}
  }

  Future<void> setDarkMode(bool dark) async {
    state = state.copyWith(themeMode: dark ? ThemeMode.dark : ThemeMode.light);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeKey, dark ? 'dark' : 'light');
    } catch (_) {}
  }

  Future<void> setLang(String langCode) async {
    if (langCode != 'ar' && langCode != 'en') return;
    state = state.copyWith(lang: langCode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLangKey, langCode);
    } catch (_) {}
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );

// ---------------------------------------------------------------------------
// 3. Auth & Granular RBAC State
// ---------------------------------------------------------------------------
class AuthState {
  final bool isInitializing;
  final bool isSubmitting;
  final String? accessToken;
  final String? refreshToken;
  final AuthUser? user;
  final AuthCapabilities? capabilities;

  const AuthState({
    this.isInitializing = true,
    this.isSubmitting = false,
    this.accessToken,
    this.refreshToken,
    this.user,
    this.capabilities,
  });

  bool get isAuthenticated =>
      user != null && (accessToken?.isNotEmpty ?? false);

  bool hasPermission(String code) {
    if (capabilities?.isSuperAdmin == true) return true;
    return capabilities?.permissions.contains(code) ?? false;
  }

  AuthState copyWith({
    bool? isInitializing,
    bool? isSubmitting,
    String? accessToken,
    String? refreshToken,
    AuthUser? user,
    AuthCapabilities? capabilities,
    bool clearSession = false,
  }) {
    if (clearSession) {
      return AuthState(
        isInitializing: isInitializing ?? this.isInitializing,
        isSubmitting: isSubmitting ?? this.isSubmitting,
      );
    }
    return AuthState(
      isInitializing: isInitializing ?? this.isInitializing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      user: user ?? this.user,
      capabilities: capabilities ?? this.capabilities,
    );
  }
}

enum _AuthCheckResult { ok, unauthorized, transientError }

class AuthNotifier extends Notifier<AuthState> {
  static const _kAccessTokenKey = 'bawabet_mobile_access_token';
  static const _kRefreshTokenKey = 'bawabet_mobile_refresh_token';
  static const _kCachedProfileKey = 'bawabet_mobile_cached_profile_v1';

  Future<bool>? _refreshInFlight;

  static const String _envApiBase = String.fromEnvironment('API_BASE');

  static String get apiBase {
    if (_envApiBase.isNotEmpty) return _envApiBase;
    return kIsWeb
        ? '/api/v1'
        : 'https://bawabet-servert.taild0117.ts.net/api/v1';
  }

  Uri _uri(String path) => Uri.parse('$apiBase$path');

  @override
  AuthState build() {
    Future.microtask(bootstrapSession);
    return const AuthState(isInitializing: true);
  }

  Future<void> bootstrapSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedAccess = prefs.getString(_kAccessTokenKey);
      final savedRefresh = prefs.getString(_kRefreshTokenKey);

      if (savedAccess == null || savedAccess.isEmpty) {
        state = state.copyWith(isInitializing: false, clearSession: true);
        return;
      }

      // 0ms Instant SWR Hydration: render MainScreen immediately from cached profile
      // while revalidating the JWT & RBAC capabilities silently in the background.
      final cachedRaw = prefs.getString(_kCachedProfileKey);
      bool hydratedFromCache = false;
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        try {
          final parsed = jsonDecode(cachedRaw) as Map<String, dynamic>;
          if (parsed['user'] is Map<String, dynamic>) {
            state = AuthState(
              isInitializing: false,
              accessToken: savedAccess,
              refreshToken: savedRefresh,
              user: AuthUser.fromJson(parsed['user'] as Map<String, dynamic>),
              capabilities: AuthCapabilities.fromJson(
                parsed['capabilities'] as Map<String, dynamic>?,
              ),
            );
            hydratedFromCache = true;
          }
        } catch (_) {}
      }

      // Background (or foreground if cold first boot) token & RBAC verification
      final meRes = await _fetchMe(savedAccess, savedRefresh);
      if (meRes == _AuthCheckResult.unauthorized) {
        if (savedRefresh != null && savedRefresh.isNotEmpty) {
          final refreshRes = await _refreshTokens(savedRefresh);
          if (refreshRes == _AuthCheckResult.unauthorized) {
            await _clearLocalTokens();
            state = const AuthState(isInitializing: false);
            return;
          }
          if (refreshRes == _AuthCheckResult.transientError && !hydratedFromCache) {
            state = const AuthState(isInitializing: false);
            return;
          }
        } else {
          await _clearLocalTokens();
          state = const AuthState(isInitializing: false);
          return;
        }
      } else if (meRes == _AuthCheckResult.transientError && !hydratedFromCache) {
        // Network/timeout on cold boot without cache: don't wipe tokens, just finish boot
        state = const AuthState(isInitializing: false);
        return;
      }

      if (!hydratedFromCache) {
        state = state.copyWith(isInitializing: false);
      }
    } catch (_) {
      // Never wipe valid tokens on unexpected local/network exceptions
      state = state.copyWith(isInitializing: false);
    }
  }

  /// Live RBAC capability sync called automatically when SSE emits
  /// `users.changed` or `roles.changed`.
  Future<void> refreshSession() async {
    final token = state.accessToken;
    if (token == null || token.isEmpty) return;
    final res = await _fetchMe(token, state.refreshToken);
    if (res == _AuthCheckResult.unauthorized) {
      await refreshAfterUnauthorized();
    }
  }

  /// Single-flight token refresh called by ApiClient when a request returns 401.
  /// Prevents concurrent refresh-token rotation races and avoids logging out on
  /// transient network/timeout errors.
  Future<bool> refreshAfterUnauthorized() {
    final inflight = _refreshInFlight;
    if (inflight != null) return inflight;

    final future = _doRefreshAfterUnauthorized().whenComplete(() {
      _refreshInFlight = null;
    });
    _refreshInFlight = future;
    return future;
  }

  Future<bool> _doRefreshAfterUnauthorized() async {
    final refreshToken = state.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      await _clearLocalTokens();
      state = const AuthState(isInitializing: false);
      return false;
    }
    final res = await _refreshTokens(refreshToken);
    if (res == _AuthCheckResult.ok) return true;
    if (res == _AuthCheckResult.unauthorized) {
      await _clearLocalTokens();
      state = const AuthState(isInitializing: false);
    }
    return false;
  }

  Future<_AuthCheckResult> _fetchMe(String token, String? refreshToken) async {
    try {
      final res = await http
          .get(_uri('/auth/me'), headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 401 || res.statusCode == 403) {
        return _AuthCheckResult.unauthorized;
      }
      if (res.statusCode != 200) return _AuthCheckResult.transientError;
      final body =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (body['user'] is! Map<String, dynamic>) {
        return _AuthCheckResult.transientError;
      }

      await _saveProfileCache(body);
      state = state.copyWith(
        accessToken: token,
        refreshToken: refreshToken,
        user: AuthUser.fromJson(body['user'] as Map<String, dynamic>),
        capabilities: AuthCapabilities.fromJson(
          body['capabilities'] as Map<String, dynamic>?,
        ),
      );
      return _AuthCheckResult.ok;
    } catch (_) {
      return _AuthCheckResult.transientError;
    }
  }

  Future<_AuthCheckResult> _refreshTokens(String refreshToken) async {
    try {
      final res = await http
          .post(
            _uri('/auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 401 || res.statusCode == 403) {
        return _AuthCheckResult.unauthorized;
      }
      if (res.statusCode != 200) return _AuthCheckResult.transientError;
      final body =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final tokens = body['tokens'] as Map<String, dynamic>?;
      final newAccess = (tokens?['access_token'] ?? '').toString();
      final newRefresh = (tokens?['refresh_token'] ?? '').toString();
      if (newAccess.isEmpty || body['user'] is! Map<String, dynamic>) {
        return _AuthCheckResult.transientError;
      }

      await _saveTokens(newAccess, newRefresh);
      await _saveProfileCache(body);
      state = state.copyWith(
        accessToken: newAccess,
        refreshToken: newRefresh,
        user: AuthUser.fromJson(body['user'] as Map<String, dynamic>),
        capabilities: AuthCapabilities.fromJson(
          body['capabilities'] as Map<String, dynamic>?,
        ),
      );
      return _AuthCheckResult.ok;
    } catch (_) {
      return _AuthCheckResult.transientError;
    }
  }

  Future<String?> login(String username, String password) async {
    state = state.copyWith(isSubmitting: true);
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
          .timeout(const Duration(seconds: 20));

      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {}

      if (res.statusCode != 200) {
        return (body['error'] ?? 'اسم المستخدم أو كلمة المرور غير صحيحة')
            .toString();
      }

      final tokens = body['tokens'] as Map<String, dynamic>?;
      final access = (tokens?['access_token'] ?? '').toString();
      final refresh = (tokens?['refresh_token'] ?? '').toString();
      if (access.isEmpty || body['user'] is! Map<String, dynamic>) {
        return 'استجابة غير مكتملة من السيرفر';
      }

      await _saveTokens(access, refresh);
      await _saveProfileCache(body);
      state = state.copyWith(
        isSubmitting: false,
        accessToken: access,
        refreshToken: refresh,
        user: AuthUser.fromJson(body['user'] as Map<String, dynamic>),
        capabilities: AuthCapabilities.fromJson(
          body['capabilities'] as Map<String, dynamic>?,
        ),
      );
      return null;
    } catch (_) {
      return 'تعذر الاتصال بالسيرفر، يرجى التحقق من الشبكة والمحاولة مرة أخرى';
    } finally {
      state = state.copyWith(isSubmitting: false);
    }
  }

  Future<void> logout() async {
    final token = state.accessToken;
    await _clearLocalTokens();
    await ref.read(cacheStoreProvider).clearAll();
    state = const AuthState(isInitializing: false);

    if (token != null && token.isNotEmpty) {
      try {
        await http
            .post(
              _uri('/auth/logout'),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
  }

  Future<void> _saveTokens(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessTokenKey, access);
    if (refresh.isNotEmpty) {
      await prefs.setString(_kRefreshTokenKey, refresh);
    }
  }

  Future<void> _saveProfileCache(Map<String, dynamic> body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCachedProfileKey,
        jsonEncode({
          'user': body['user'],
          'capabilities': body['capabilities'],
        }),
      );
    } catch (_) {}
  }

  Future<void> _clearLocalTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessTokenKey);
    await prefs.remove(_kRefreshTokenKey);
    await prefs.remove(_kCachedProfileKey);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

// ---------------------------------------------------------------------------
// 4. Live SSE Real-Time Engine (`/api/v1/realtime/stream`)
// ---------------------------------------------------------------------------
enum RealtimeStatus { offline, reconnecting, connected }

class RealtimeState {
  final RealtimeStatus status;
  final Map<String, int> topicRevisions;
  final DateTime? lastEventAt;

  const RealtimeState({
    this.status = RealtimeStatus.offline,
    this.topicRevisions = const {},
    this.lastEventAt,
  });

  int revisionOf(String topic) => topicRevisions[topic] ?? 0;

  RealtimeState copyWith({
    RealtimeStatus? status,
    Map<String, int>? topicRevisions,
    DateTime? lastEventAt,
  }) {
    return RealtimeState(
      status: status ?? this.status,
      topicRevisions: topicRevisions ?? this.topicRevisions,
      lastEventAt: lastEventAt ?? this.lastEventAt,
    );
  }
}

class RealtimeNotifier extends Notifier<RealtimeState> {
  final SseTransport _transport = SseTransport();
  final Set<String> _pendingTopics = {};
  Timer? _flushTimer;
  Timer? _reconnectTimer;
  int _backoffMs = 1000;
  bool _disposed = false;

  @override
  RealtimeState build() {
    _disposed = false;
    final auth = ref.watch(authProvider);

    ref.onDispose(() {
      _disposed = true;
      _flushTimer?.cancel();
      _reconnectTimer?.cancel();
      _transport.close();
    });

    if (auth.isAuthenticated && (auth.accessToken?.isNotEmpty ?? false)) {
      Future.microtask(() => _connect(auth.accessToken!));
      return const RealtimeState(status: RealtimeStatus.reconnecting);
    } else {
      _transport.close();
      return const RealtimeState(status: RealtimeStatus.offline);
    }
  }

  void _connect(String token) {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    final base = AuthNotifier.apiBase.replaceAll(RegExp(r'/+$'), '');
    final url =
        '$base/realtime/stream?token=${Uri.encodeQueryComponent(token)}';

    _transport.connect(
      url: url,
      onConnected: () {
        if (_disposed) return;
        _backoffMs = 1000;
        state = state.copyWith(status: RealtimeStatus.connected);
      },
      onEvent: (topic, _) {
        if (_disposed) return;
        _pendingTopics.add(topic);
        _flushTimer ??= Timer(const Duration(milliseconds: 120), _flushTopics);
      },
      onError: () {
        if (_disposed) return;
        _transport.close();
        state = state.copyWith(status: RealtimeStatus.reconnecting);
        _reconnectTimer?.cancel();
        _reconnectTimer = Timer(Duration(milliseconds: _backoffMs), () {
          _backoffMs = (_backoffMs * 2).clamp(1000, 10000);
          final latestToken = ref.read(authProvider).accessToken;
          if (latestToken != null && latestToken.isNotEmpty) {
            _connect(latestToken);
          }
        });
      },
    );
  }

  void _flushTopics() {
    _flushTimer = null;
    if (_disposed || _pendingTopics.isEmpty) return;

    final topics = List<String>.from(_pendingTopics);
    _pendingTopics.clear();

    final nextRevs = Map<String, int>.from(state.topicRevisions);
    final cache = ref.read(cacheStoreProvider);
    bool shouldRefreshAuth = false;

    for (final topic in topics) {
      nextRevs[topic] = (nextRevs[topic] ?? 0) + 1;
      // Invalidate local SWR cache prefix matching the module
      final modulePrefix = topic.split('.').first;
      if (modulePrefix.isNotEmpty) {
        cache.invalidatePrefix(modulePrefix);
      }
      if (topic == 'users.changed' || topic == 'roles.changed') {
        shouldRefreshAuth = true;
      }
    }
    // Always bump dashboard revision on any data mutation
    nextRevs['dashboard.changed'] = (nextRevs['dashboard.changed'] ?? 0) + 1;
    cache.invalidatePrefix('dashboard');

    state = state.copyWith(
      topicRevisions: nextRevs,
      lastEventAt: DateTime.now(),
    );

    if (shouldRefreshAuth) {
      ref.read(authProvider.notifier).refreshSession();
    }
  }
}

final realtimeProvider = NotifierProvider<RealtimeNotifier, RealtimeState>(
  RealtimeNotifier.new,
);

/// Convenience selector: watch a single SSE topic's revision counter.
/// Usage inside any future ERP provider:
/// `ref.watch(topicRevisionProvider('contracts.changed'));`
final topicRevisionProvider = Provider.family<int, String>((ref, topic) {
  return ref.watch(
    realtimeProvider.select((s) => s.topicRevisions[topic] ?? 0),
  );
});

/// Syncs global display settings (`hide_decimals`) from backend & SSE `settings.changed`.
final displaySettingsProvider = FutureProvider<bool>((ref) async {
  final token = ref.watch(authProvider.select((s) => s.accessToken));
  ref.watch(topicRevisionProvider('settings.changed'));

  try {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getBool('bawabet_hide_decimals');
    if (cached != null) {
      setGlobalHideDecimals(cached);
    }
    if (token == null || token.isEmpty) {
      return cached ?? false;
    }
    final base = AuthNotifier.apiBase.replaceAll(RegExp(r'/+$'), '');
    final res = await http.get(
      Uri.parse('$base/display-settings'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final hide = decoded['hide_decimals'] == true;
      setGlobalHideDecimals(hide);
      await prefs.setBool('bawabet_hide_decimals', hide);
      return hide;
    }
    return cached ?? false;
  } catch (_) {
    return getGlobalHideDecimals();
  }
});

// ---------------------------------------------------------------------------
// 5. Instant PWA Auto-Update Watcher
// ---------------------------------------------------------------------------
class PwaUpdateState {
  final String currentBuildId;
  final String? latestBuildId;
  final bool updateAvailable;
  final bool checking;

  const PwaUpdateState({
    this.currentBuildId = '',
    this.latestBuildId,
    this.updateAvailable = false,
    this.checking = false,
  });

  PwaUpdateState copyWith({
    String? currentBuildId,
    String? latestBuildId,
    bool? updateAvailable,
    bool? checking,
  }) {
    return PwaUpdateState(
      currentBuildId: currentBuildId ?? this.currentBuildId,
      latestBuildId: latestBuildId ?? this.latestBuildId,
      updateAvailable: updateAvailable ?? this.updateAvailable,
      checking: checking ?? this.checking,
    );
  }
}

class PwaUpdateNotifier extends Notifier<PwaUpdateState> {
  void Function()? _unsubscribe;

  @override
  PwaUpdateState build() {
    _unsubscribe = PwaInstallBridge.listenForUpdates((latestId) {
      state = state.copyWith(updateAvailable: true, latestBuildId: latestId);
    });
    ref.onDispose(() {
      _unsubscribe?.call();
    });
    return PwaUpdateState(currentBuildId: PwaInstallBridge.buildId);
  }

  Future<bool> checkNow() async {
    state = state.copyWith(checking: true);
    final hasUpdate = await PwaInstallBridge.checkForUpdate();
    state = state.copyWith(
      checking: false,
      updateAvailable: hasUpdate || state.updateAvailable,
    );
    return hasUpdate;
  }

  Future<void> applyUpdate() async {
    await PwaInstallBridge.applyUpdate();
  }
}

final pwaUpdateProvider = NotifierProvider<PwaUpdateNotifier, PwaUpdateState>(
  PwaUpdateNotifier.new,
);

// ---------------------------------------------------------------------------
// 6. Active Navigation Destination
// ---------------------------------------------------------------------------
class ActiveDestinationNotifier extends Notifier<String> {
  @override
  String build() => 'home';

  void select(String id) => state = id;
}

final activeDestinationProvider =
    NotifierProvider<ActiveDestinationNotifier, String>(
      ActiveDestinationNotifier.new,
    );
