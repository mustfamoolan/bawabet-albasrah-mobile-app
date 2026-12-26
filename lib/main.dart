import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BawabetMobileApp());
}

/// Bawabet Al-Basrah ERP — Flutter Mobile PWA Starter (arsif theme).
class BawabetMobileApp extends StatelessWidget {
  const BawabetMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بوابة البصرة',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF2F7FC),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF18181B),
          onPrimary: Colors.white,
          surface: Color(0xFFF2F7FC),
          onSurface: Color(0xFF18181B),
          secondary: Color(0xFFE8F1FA),
          onSecondary: Color(0xFF18181B),
          outline: Color(0xFFD5E3F2),
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const MobileBootstrapScreen(),
    );
  }
}

class MobileBootstrapScreen extends StatefulWidget {
  const MobileBootstrapScreen({super.key});

  @override
  State<MobileBootstrapScreen> createState() => _MobileBootstrapScreenState();
}

class _MobileBootstrapScreenState extends State<MobileBootstrapScreen> {
  bool _checking = true;
  bool _online = false;
  String _statusText = 'جاري فحص الاتصال بالسيرفر...';

  @override
  void initState() {
    super.initState();
    _checkServerHealth();
  }

  Future<void> _checkServerHealth() async {
    setState(() {
      _checking = true;
      _statusText = 'جاري فحص الاتصال بالسيرفر...';
    });
    try {
      final res = await http
          .get(Uri.parse('/api/v1/health'))
          .timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        String label = 'متصل بالسيرفر بنجاح (HTTP ${res.statusCode})';
        try {
          final body = jsonDecode(res.body);
          if (body is Map && body['status'] != null) {
            label = 'متصل بسيرفر بوابة البصرة (${body['status']})';
          }
        } catch (_) {}
        setState(() {
          _online = true;
          _checking = false;
          _statusText = label;
        });
      } else {
        setState(() {
          _online = false;
          _checking = false;
          _statusText = 'استجابة غير متوقعة من السيرفر (HTTP ${res.statusCode})';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _online = false;
        _checking = false;
        _statusText = 'تعذر الاتصال بالسيرفر حالياً';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 112,
                    height: 112,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'بوابة البصرة — تطبيق الموبايل',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF18181B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Flutter Mobile PWA · arsif Architecture',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF52525B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFD5E3F2)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_checking)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF18181B),
                                ),
                              )
                            else
                              Icon(
                                _online
                                    ? Icons.check_circle_rounded
                                    : Icons.error_outline_rounded,
                                size: 20,
                                color: _online
                                    ? const Color(0xFF047857)
                                    : const Color(0xFFDC2626),
                              ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _statusText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF18181B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: FilledButton.icon(
                            onPressed: _checking ? null : _checkServerHealth,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF18181B),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text(
                              'إعادة فحص الاتصال',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
