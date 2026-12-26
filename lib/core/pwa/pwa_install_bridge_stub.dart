class PwaInstallBridge {
  static bool get isWeb => false;
  static String get buildId => 'native';
  static bool get isStandalone => true;
  static bool get isIOS => false;
  static bool get canNativePrompt => false;

  static Future<String> triggerInstall() async => 'unavailable';
  static Future<bool> checkForUpdate() async => false;
  static Future<void> applyUpdate() async {}
  static void Function() listenForUpdates(void Function(String buildId) onUpdate) =>
      () {};
}
