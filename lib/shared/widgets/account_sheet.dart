import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/pwa/pwa_install_bridge.dart';
import '../../core/pwa/pwa_install_sheet.dart';
import '../../core/theme/arsif_tokens.dart';

/// Clean bottom sheet opened when tapping the user's name in the minimal AppBar.
/// Holds Light/Dark theme switch, Arabic/English switch, Instant Update check,
/// PWA install, and Logout.
class AccountSheet {
  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _AccountSheetBody(),
    );
  }
}

class _AccountSheetBody extends ConsumerStatefulWidget {
  const _AccountSheetBody();

  @override
  ConsumerState<_AccountSheetBody> createState() => _AccountSheetBodyState();
}

class _AccountSheetBodyState extends ConsumerState<_AccountSheetBody> {
  String? _updateMessage;

  Future<void> _handleCheckUpdate() async {
    final isAr = ref.read(appSettingsProvider).isAr;
    final s = AppStrings(isAr);
    final hasUpdate = await ref.read(pwaUpdateProvider.notifier).checkNow();
    if (!mounted) return;
    if (hasUpdate) {
      await ref.read(pwaUpdateProvider.notifier).applyUpdate();
    } else {
      setState(() => _updateMessage = s.upToDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final settings = ref.watch(appSettingsProvider);
    final auth = ref.watch(authProvider);
    final pwa = ref.watch(pwaUpdateProvider);
    final s = AppStrings(settings.isAr);
    final user = auth.user;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: settings.textDirection,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: EdgeInsets.fromLTRB(18, 12, 18, 16 + bottomInset),
        decoration: BoxDecoration(
          color: c.floatingSurface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),

            // User Profile Header
            Row(
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 42,
                  height: 42,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? '',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        user?.primaryRoleAr ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: c.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Theme & Language Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: c.panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        settings.isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        size: 20,
                        color: c.ink,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.darkMode,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: settings.isDark,
                        onChanged: (v) =>
                            ref.read(appSettingsProvider.notifier).setDarkMode(v),
                      ),
                    ],
                  ),
                  Divider(height: 1, color: c.border),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Icon(Icons.translate_rounded, size: 20, color: c.ink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.language,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: c.canvas,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: c.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _LangPill(
                                label: 'العربية',
                                active: settings.isAr,
                                onTap: () => ref
                                    .read(appSettingsProvider.notifier)
                                    .setLang('ar'),
                              ),
                              _LangPill(
                                label: 'EN',
                                active: !settings.isAr,
                                onTap: () => ref
                                    .read(appSettingsProvider.notifier)
                                    .setLang('en'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (PwaInstallBridge.isWeb) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: pwa.checking
                      ? null
                      : (pwa.updateAvailable
                          ? () => ref.read(pwaUpdateProvider.notifier).applyUpdate()
                          : _handleCheckUpdate),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pwa.updateAvailable ? c.accentFg : c.ink,
                    backgroundColor:
                        pwa.updateAvailable ? c.accent : Colors.transparent,
                    side: BorderSide(
                      color: pwa.updateAvailable ? c.accent : c.border,
                    ),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: pwa.checking
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.ink,
                          ),
                        )
                      : Icon(
                          pwa.updateAvailable
                              ? Icons.system_update_rounded
                              : Icons.refresh_rounded,
                          size: 19,
                        ),
                  label: Text(
                    pwa.updateAvailable
                        ? s.updateNow
                        : (_updateMessage ?? s.checkUpdate),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],

            if (PwaInstallBridge.isWeb && !PwaInstallBridge.isStandalone) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    PwaInstallSheet.show(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.ink,
                    side: BorderSide(color: c.border),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.install_mobile_rounded, size: 19),
                  label: Text(
                    s.installApp,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await ref.read(authProvider.notifier).logout();
                },
                style: TextButton.styleFrom(
                  foregroundColor: c.danger,
                  backgroundColor: c.dangerSoft,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: Text(
                  s.logout,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _LangPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? c.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? c.accentFg : c.inkMuted,
          ),
        ),
      ),
    );
  }
}
