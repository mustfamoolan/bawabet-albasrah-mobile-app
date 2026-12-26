import 'package:flutter/material.dart';
import 'core/auth/auth_service.dart';
import 'core/settings/app_settings_controller.dart';
import 'core/theme/arsif_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/main_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BawabetMobileApp());
}

class BawabetMobileApp extends StatefulWidget {
  const BawabetMobileApp({super.key});

  @override
  State<BawabetMobileApp> createState() => _BawabetMobileAppState();
}

class _BawabetMobileAppState extends State<BawabetMobileApp> {
  final AuthController _auth = AuthController();
  final AppSettingsController _settings = AppSettingsController();

  @override
  void initState() {
    super.initState();
    _settings.load();
    _auth.bootstrapSession();
  }

  @override
  void dispose() {
    _auth.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_auth, _settings]),
      builder: (context, _) {
        return MaterialApp(
          title: _settings.isAr ? 'بوابة البصرة' : 'Bawabet Al-Basrah',
          debugShowCheckedModeBanner: false,
          themeMode: _settings.themeMode,
          theme: buildArsifTheme(brightness: Brightness.light),
          darkTheme: buildArsifTheme(brightness: Brightness.dark),
          builder: (context, child) {
            return Directionality(
              textDirection: _settings.textDirection,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _auth.isInitializing
              ? const _BootLoadingScreen()
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: _auth.isAuthenticated
                      ? MainScreen(
                          key: const ValueKey('main'),
                          auth: _auth,
                          settings: _settings,
                        )
                      : LoginScreen(
                          key: const ValueKey('login'),
                          auth: _auth,
                          settings: _settings,
                        ),
                ),
        );
      },
    );
  }
}

class _BootLoadingScreen extends StatelessWidget {
  const _BootLoadingScreen();

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 96,
              height: 96,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
