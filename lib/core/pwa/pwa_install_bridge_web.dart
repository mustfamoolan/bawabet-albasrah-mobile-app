import 'dart:js_interop';
import 'package:web/web.dart' as web;

@JS('__bawabetPwa')
external _BawabetPwaJs? get _pwaJs;

extension type _BawabetPwaJs(JSObject _) implements JSObject {
  external JSString getBuildId();
  external JSString getLatestBuildId();
  external bool isStandalone();
  external bool isIOS();
  external bool canPrompt();
  external JSPromise<JSString> triggerInstall();
  external JSPromise<JSBoolean> checkForUpdate();
  external JSPromise<JSAny?> applyUpdate();
}

class PwaInstallBridge {
  static bool get isWeb => true;

  static String get buildId {
    try {
      return _pwaJs?.getBuildId().toDart ?? '';
    } catch (_) {
      return '';
    }
  }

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

  static Future<bool> checkForUpdate() async {
    try {
      final js = _pwaJs;
      if (js == null) return false;
      final res = await js.checkForUpdate().toDart;
      return res.toDart;
    } catch (_) {
      return false;
    }
  }

  static Future<void> applyUpdate() async {
    try {
      final js = _pwaJs;
      if (js == null) return;
      await js.applyUpdate().toDart;
    } catch (_) {}
  }

  static void Function() listenForUpdates(void Function(String buildId) onUpdate) {
    final listener = ((web.Event _) {
      final latest = _pwaJs?.getLatestBuildId().toDart ?? '';
      onUpdate(latest);
    }).toJS;
    web.window.addEventListener('bawabet-pwa-update', listener);
    return () => web.window.removeEventListener('bawabet-pwa-update', listener);
  }
}
