import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/app_providers.dart';
import 'core/theme/arsif_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/main_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: BawabetMobileApp(),
    ),
  );
}

class BawabetMobileApp extends ConsumerWidget {
  const BawabetMobileApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final auth = ref.watch(authProvider);

    // Keep SSE realtime, display settings & PWA auto-update watchers alive at app root
    ref.watch(realtimeProvider);
    ref.watch(displaySettingsProvider);
    ref.watch(pwaUpdateProvider);

    return MaterialApp(
      title: settings.isAr ? 'بوابة البصرة' : 'Bawabet Al-Basrah',
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: buildArsifTheme(brightness: Brightness.light),
      darkTheme: buildArsifTheme(brightness: Brightness.dark),
      builder: (context, child) {
        return Directionality(
          textDirection: settings.textDirection,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: auth.isInitializing
          ? const _BootLoadingScreen()
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: auth.isAuthenticated
                  ? const MainScreen(key: ValueKey('main'))
                  : const LoginScreen(key: ValueKey('login')),
            ),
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
