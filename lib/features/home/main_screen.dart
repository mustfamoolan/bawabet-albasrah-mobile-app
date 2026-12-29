import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/navigation/mobile_destinations.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/arsif_tokens.dart';
import '../../shared/widgets/account_sheet.dart';
import '../../shared/widgets/bawabet_app_bar.dart';
import '../../shared/widgets/floating_dock_nav.dart';
import '../invoices/screens/invoices_tree_screen.dart';
import '../storage/screens/archive_screen.dart';

/// Main application shell hosting the minimal Top App Bar, active page canvas,
/// instant PWA update banner, and the Floating Pill Dock + Detached Launcher Grid.
class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  bool _launcherOpen = false;

  void _openNotificationsSheet() {
    final c = context.arsif;
    final settings = ref.read(appSettingsProvider);
    final s = AppStrings(settings.isAr);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).padding.bottom;
        return Directionality(
          textDirection: settings.textDirection,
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
    final settings = ref.watch(appSettingsProvider);
    final auth = ref.watch(authProvider);
    final activeId = ref.watch(activeDestinationProvider);
    final pwaUpdate = ref.watch(pwaUpdateProvider);
    final isAr = settings.isAr;
    final s = AppStrings(isAr);

    final dockItems = MobileDestinations.dockItems(auth.hasPermission);
    final launcherItems = MobileDestinations.launcherItems(auth.hasPermission);
    final activeDest = MobileDestinations.findById(activeId);

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: BawabetAppBar(
        user: auth.user,
        activePageLabel: activeDest.label(isAr),
        onAccountTap: () => AccountSheet.show(context),
        onNotificationsTap: _openNotificationsSheet,
      ),
      body: Stack(
        children: [
          // Active Screen Canvas
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: (activeId == 'invoices' || activeId == 'invoices_tree')
                  ? const InvoicesTreeScreen(key: ValueKey('invoices_tree'))
                  : activeId == 'storage'
                      ? const ArchiveScreen(key: ValueKey('storage'))
                      : _EmptyModuleCanvas(
                          key: ValueKey(activeId),
                          destination: activeDest,
                          isAr: isAr,
                        ),
            ),
          ),

          // Instant Update Pill (appears only when a newer build is detected mid-session)
          if (pwaUpdate.updateAvailable)
            Positioned(
              top: 10,
              left: 16,
              right: 16,
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => ref.read(pwaUpdateProvider.notifier).applyUpdate(),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.system_update_rounded,
                            size: 16,
                            color: c.accentFg,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            s.updateNow,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.accentFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Floating Pill Bottom Dock + Detached Circular Button + 4-Column Launcher Grid
          FloatingDockOverlay(
            dockItems: dockItems,
            launcherItems: launcherItems,
            activeId: activeId,
            menuOpen: _launcherOpen,
            isAr: isAr,
            onSelect: (id) =>
                ref.read(activeDestinationProvider.notifier).select(id),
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
