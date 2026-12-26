import 'package:flutter/material.dart';
import '../../core/auth/auth_service.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/navigation/mobile_destinations.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../core/theme/arsif_tokens.dart';
import '../../shared/widgets/account_sheet.dart';
import '../../shared/widgets/bawabet_app_bar.dart';
import '../../shared/widgets/floating_dock_nav.dart';

/// Main application shell hosting the minimal Top App Bar, active page canvas,
/// and the Floating Pill Dock + Detached Launcher Grid.
class MainScreen extends StatefulWidget {
  final AuthController auth;
  final AppSettingsController settings;

  const MainScreen({
    super.key,
    required this.auth,
    required this.settings,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  String _activeId = 'home';
  bool _launcherOpen = false;

  void _openNotificationsSheet() {
    final c = context.arsif;
    final s = AppStrings(widget.settings.isAr);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).padding.bottom;
        return Directionality(
          textDirection: widget.settings.textDirection,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: EdgeInsets.fromLTRB(18, 12, 18, 22 + bottomInset),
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
                Row(
                  children: [
                    Icon(Icons.notifications_none_rounded, size: 21, color: c.ink),
                    const SizedBox(width: 8),
                    Text(
                      s.notifications,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Icon(Icons.notifications_paused_outlined, size: 36, color: c.inkMuted),
                const SizedBox(height: 8),
                Text(
                  s.noNotifications,
                  style: TextStyle(fontSize: 13, color: c.inkMuted),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final isAr = widget.settings.isAr;
    final dockItems = MobileDestinations.dockItems(widget.auth);
    final launcherItems = MobileDestinations.launcherItems(widget.auth);
    final activeDest = MobileDestinations.findById(_activeId);

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: BawabetAppBar(
        user: widget.auth.user,
        activePageLabel: activeDest.label(isAr),
        onAccountTap: () => AccountSheet.show(
          context: context,
          auth: widget.auth,
          settings: widget.settings,
        ),
        onNotificationsTap: _openNotificationsSheet,
      ),
      body: Stack(
        children: [
          // Active Screen Canvas (clean shell ready for each module)
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _EmptyModuleCanvas(
                key: ValueKey(_activeId),
                destination: activeDest,
                isAr: isAr,
              ),
            ),
          ),

          // Floating Pill Bottom Dock + Detached Circular Button + 4-Column Launcher Grid
          FloatingDockOverlay(
            dockItems: dockItems,
            launcherItems: launcherItems,
            activeId: _activeId,
            menuOpen: _launcherOpen,
            isAr: isAr,
            onSelect: (id) => setState(() => _activeId = id),
            onToggleMenu: () => setState(() => _launcherOpen = !_launcherOpen),
            onCloseMenu: () => setState(() => _launcherOpen = false),
          ),
        ],
      ),
    );
  }
}

class _EmptyModuleCanvas extends StatelessWidget {
  final MobileDestination destination;
  final bool isAr;

  const _EmptyModuleCanvas({
    super.key,
    required this.destination,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.border),
              ),
              child: Icon(destination.activeIcon, size: 28, color: c.ink),
            ),
            const SizedBox(height: 12),
            Text(
              destination.label(isAr),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
