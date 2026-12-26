import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/arsif_theme.dart';
import 'pwa_install_bridge.dart';

class PwaInstallSheet {
  static const _kDismissedAtKey = 'bawabet_mobile_pwa_dismissed_at';
  static bool _shownThisSession = false;

  /// Automatically shows the install bottom sheet on mobile web browsers
  /// (iPhone Safari, Android Chrome, Edge, Samsung Internet, etc.)
  /// unless the app is already running as an installed standalone PWA.
  static Future<void> maybeShow(BuildContext context) async {
    if (_shownThisSession) return;
    if (!PwaInstallBridge.isWeb) return;
    if (PwaInstallBridge.isStandalone) return;

    final prefs = await SharedPreferences.getInstance();
    final dismissedMs = prefs.getInt(_kDismissedAtKey) ?? 0;
    if (dismissedMs > 0) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - dismissedMs;
      // Don't re-nag for 24 hours after tapping "لاحقاً"
      if (elapsed < const Duration(hours: 24).inMilliseconds) {
        return;
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!context.mounted) return;
    if (PwaInstallBridge.isStandalone) return;

    _shownThisSession = true;
    await show(context);
  }

  static Future<void> show(BuildContext context) async {
    final isIOS = PwaInstallBridge.isIOS;
    final canPrompt = PwaInstallBridge.canNativePrompt;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: _InstallSheetBody(
          isIOS: isIOS,
          canPrompt: canPrompt,
          onDismiss: () async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(
              _kDismissedAtKey,
              DateTime.now().millisecondsSinceEpoch,
            );
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          onInstalled: () {
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
        ),
      ),
    );
  }
}

class _InstallSheetBody extends StatefulWidget {
  final bool isIOS;
  final bool canPrompt;
  final Future<void> Function() onDismiss;
  final VoidCallback onInstalled;

  const _InstallSheetBody({
    required this.isIOS,
    required this.canPrompt,
    required this.onDismiss,
    required this.onInstalled,
  });

  @override
  State<_InstallSheetBody> createState() => _InstallSheetBodyState();
}

class _InstallSheetBodyState extends State<_InstallSheetBody> {
  bool _installing = false;

  Future<void> _handleNativeInstall() async {
    setState(() => _installing = true);
    final outcome = await PwaInstallBridge.triggerInstall();
    if (!mounted) return;
    setState(() => _installing = false);
    if (outcome == 'accepted') {
      widget.onInstalled();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 18 + bottomInset),
      decoration: BoxDecoration(
        color: ArsifColors.canvas,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ArsifColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: ArsifColors.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 16),

          // Header: Unboxed Logo + Title
          Row(
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 54,
                height: 54,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تثبيت تطبيق بوابة البصرة',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: ArsifColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'افتح التطبيق بملء الشاشة مباشرة من الشاشة الرئيسية',
                      style: TextStyle(
                        fontSize: 12,
                        color: ArsifColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (widget.canPrompt) ...[
            FilledButton.icon(
              onPressed: _installing ? null : _handleNativeInstall,
              icon: _installing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.download_rounded, size: 20),
              label: Text(_installing ? 'جاري التثبيت...' : 'تثبيت التطبيق الآن'),
            ),
          ] else if (widget.isIOS) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArsifColors.panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ArsifColors.border),
              ),
              child: const Column(
                children: [
                  _GuideStep(
                    step: '1',
                    icon: Icons.ios_share_rounded,
                    text: 'اضغط على زر المشاركة (Share) في أسفل متصفح Safari',
                  ),
                  SizedBox(height: 10),
                  _GuideStep(
                    step: '2',
                    icon: Icons.add_box_outlined,
                    text: 'اختر «إضافة إلى الشاشة الرئيسية» ثم اضغط «إضافة»',
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ArsifColors.panel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ArsifColors.border),
              ),
              child: const Column(
                children: [
                  _GuideStep(
                    step: '1',
                    icon: Icons.more_vert_rounded,
                    text: 'اضغط على قائمة المتصفح (⋮)',
                  ),
                  SizedBox(height: 10),
                  _GuideStep(
                    step: '2',
                    icon: Icons.install_mobile_rounded,
                    text: 'اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية»',
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: TextButton(
              onPressed: widget.onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: ArsifColors.inkMuted,
              ),
              child: const Text(
                'لاحقاً',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final String step;
  final IconData icon;
  final String text;

  const _GuideStep({
    required this.step,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ArsifColors.ink,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            step,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Icon(icon, size: 19, color: ArsifColors.ink),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: ArsifColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
