import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Web EventSource transport for `/api/v1/realtime/stream`.
class SseTransport {
  web.EventSource? _es;

  void connect({
    required String url,
    required void Function() onConnected,
    required void Function(String topic, Map<String, dynamic> payload) onEvent,
    required void Function() onError,
  }) {
    close();
    final es = web.EventSource(url);
    _es = es;

    es.addEventListener(
      'connected',
      ((web.Event _) {
        onConnected();
      }).toJS,
    );

    es.onmessage = ((web.MessageEvent event) {
      final raw = event.data;
      if (raw == null) return;
      try {
        final str = (raw as JSString).toDart;
        if (str.isEmpty) return;
        final parsed = jsonDecode(str);
        if (parsed is Map<String, dynamic>) {
          final topic = (parsed['topic'] ?? '').toString();
          if (topic.isNotEmpty) {
            onEvent(topic, parsed);
          }
        }
      } catch (_) {
        // Ignore keepalive / malformed frames
      }
    }).toJS;

    es.onerror = ((web.Event _) {
      onError();
    }).toJS;
  }

  void close() {
    try {
      _es?.close();
    } catch (_) {}
    _es = null;
  }
}
