import 'package:flutter/material.dart';
import 'core/auth/auth_service.dart';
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

  @override
  void initState() {
    super.initState();
    _auth.bootstrapSession();
  }

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بوابة البصرة',
      debugShowCheckedModeBanner: false,
      theme: buildArsifTheme(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedBuilder(
        animation: _auth,
        builder: (context, _) {
          if (_auth.isInitializing) {
            return const _BootLoadingScreen();
          }
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: _auth.isAuthenticated
                ? MainScreen(key: const ValueKey('main'), auth: _auth)
                : LoginScreen(key: const ValueKey('login'), auth: _auth),
          );
        },
      ),
    );
  }
}

class _BootLoadingScreen extends StatelessWidget {
  const _BootLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArsifColors.canvas,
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
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: ArsifColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
