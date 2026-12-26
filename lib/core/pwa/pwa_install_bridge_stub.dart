class PwaInstallBridge {
  static bool get isWeb => false;
  static bool get isStandalone => true;
  static bool get isIOS => false;
  static bool get canNativePrompt => false;

  static Future<String> triggerInstall() async => 'unavailable';
}
