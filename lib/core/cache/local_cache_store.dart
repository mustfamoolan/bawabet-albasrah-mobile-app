import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Two-tier Stale-While-Revalidate (SWR) local cache:
/// - L1: Instant in-memory Map (0ms reads)
/// - L2: SharedPreferences persistence across app restarts / PWA launches
///
/// Every ERP module stores API responses under namespaced keys
/// (e.g. `contracts:list:p1`, `dashboard:summary`) and invalidates by prefix
/// whenever a matching SSE realtime topic arrives.
class LocalCacheStore {
  static const String _storagePrefix = 'bawabet_cache_v1:';

  final Map<String, _CacheEntry> _memory = {};

  Future<T?> get<T>(
    String key, {
    Duration? maxAge,
    T Function(dynamic raw)? decoder,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // 1. L1 Memory hit
    final mem = _memory[key];
    if (mem != null) {
      if (maxAge == null || (now - mem.savedAtMs) <= maxAge.inMilliseconds) {
        return decoder != null ? decoder(mem.data) : mem.data as T?;
      }
    }

    // 2. L2 SharedPreferences hit
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawStr = prefs.getString('$_storagePrefix$key');
      if (rawStr == null || rawStr.isEmpty) return null;
      final decoded = jsonDecode(rawStr) as Map<String, dynamic>;
      final savedAtMs = (decoded['ts'] as num?)?.toInt() ?? 0;
      if (maxAge != null && (now - savedAtMs) > maxAge.inMilliseconds) {
        return null;
      }
      final data = decoded['data'];
      _memory[key] = _CacheEntry(data: data, savedAtMs: savedAtMs);
      return decoder != null ? decoder(data) : data as T?;
    } catch (_) {
      return null;
    }
  }

  Future<void> set(String key, dynamic data) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _memory[key] = _CacheEntry(data: data, savedAtMs: now);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_storagePrefix$key',
        jsonEncode({'ts': now, 'data': data}),
      );
    } catch (_) {
      // Ignore storage quota errors; L1 memory cache remains active
    }
  }

  Future<void> invalidatePrefix(String prefix) async {
    _memory.removeWhere((k, _) => k.startsWith(prefix));
    try {
      final prefs = await SharedPreferences.getInstance();
      final fullPrefix = '$_storagePrefix$prefix';
      for (final k in prefs.getKeys()) {
        if (k.startsWith(fullPrefix)) {
          await prefs.remove(k);
        }
      }
    } catch (_) {}
  }

  Future<void> clearAll() async {
    _memory.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        if (k.startsWith(_storagePrefix)) {
          await prefs.remove(k);
        }
      }
    } catch (_) {}
  }
}

class _CacheEntry {
  final dynamic data;
  final int savedAtMs;
  const _CacheEntry({required this.data, required this.savedAtMs});
}
