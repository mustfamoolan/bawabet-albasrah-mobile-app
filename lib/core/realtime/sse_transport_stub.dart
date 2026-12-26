/// Non-web stub transport (Android/iOS will use HTTP chunked SSE stream).
class SseTransport {
  void connect({
    required String url,
    required void Function() onConnected,
    required void Function(String topic, Map<String, dynamic> payload) onEvent,
    required void Function() onError,
  }) {}

  void close() {}
}
