import 'package:flutter/material.dart';
import '../../core/auth/auth_service.dart';
import '../../core/theme/arsif_theme.dart';

/// Clean empty Main Screen shell after successful sign-in.
/// Ready to host the planned Bottom Navigation & ERP modules next.
class MainScreen extends StatelessWidget {
  final AuthController auth;

  const MainScreen({super.key, required this.auth});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: ArsifColors.canvas,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: ArsifColors.border),
          ),
          title: const Text(
            'تسجيل الخروج',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: const Text(
            'هل تريد تسجيل الخروج من حسابك؟',
            style: TextStyle(fontSize: 13.5, color: ArsifColors.inkMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                minimumSize: const Size(84, 40),
                backgroundColor: ArsifColors.danger,
              ),
              child: const Text('خروج'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await auth.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.user;
    return Scaffold(
      backgroundColor: ArsifColors.canvas,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 34,
              height: 34,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user?.displayName ?? 'بوابة البصرة',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: ArsifColors.ink,
                    ),
                  ),
                  Text(
                    user?.primaryRoleAr ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: ArsifColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(
              Icons.logout_rounded,
              size: 21,
              color: ArsifColors.ink,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 46,
                  color: ArsifColors.success,
                ),
                const SizedBox(height: 12),
                Text(
                  'أهلاً بك، ${user?.displayName ?? ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ArsifColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'الشاشة الرئيسية جاهزة للتخطيط والبناء',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: ArsifColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
