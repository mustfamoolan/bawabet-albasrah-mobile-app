import 'dart:js_interop';

@JS('__bawabetPwa')
external _BawabetPwaJs? get _pwaJs;

extension type _BawabetPwaJs(JSObject _) implements JSObject {
  external bool isStandalone();
  external bool isIOS();
  external bool canPrompt();
  external JSPromise<JSString> triggerInstall();
}

class PwaInstallBridge {
  static bool get isWeb => true;

  static bool get isStandalone {
    try {
      return _pwaJs?.isStandalone() ?? false;
    } catch (_) {
      return false;
    }
  }

  static bool get isIOS {
    try {
      return _pwaJs?.isIOS() ?? false;
    } catch (_) {
      return false;
    }
  }

  static bool get canNativePrompt {
    try {
      return _pwaJs?.canPrompt() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> triggerInstall() async {
    try {
      final js = _pwaJs;
      if (js == null) return 'unavailable';
      final result = await js.triggerInstall().toDart;
      return result.toDart;
    } catch (_) {
      return 'error';
    }
  }
}
