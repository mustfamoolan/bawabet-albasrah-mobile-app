import 'package:flutter/material.dart';
import '../../core/navigation/mobile_destinations.dart';
import '../../core/theme/arsif_tokens.dart';

/// Floating Pill Bottom Navigation + Detached Circular Launcher Button +
/// Floating 4-Column Rounded-Square Grid Overlay (clean architectural `arsif` style).
class FloatingDockOverlay extends StatelessWidget {
  final List<MobileDestination> dockItems;
  final List<MobileDestination> launcherItems;
  final String activeId;
  final bool menuOpen;
  final bool isAr;
  final ValueChanged<String> onSelect;
  final VoidCallback onToggleMenu;
  final VoidCallback onCloseMenu;

  const FloatingDockOverlay({
    super.key,
    required this.dockItems,
    required this.launcherItems,
    required this.activeId,
    required this.menuOpen,
    required this.isAr,
    required this.onSelect,
    required this.onToggleMenu,
    required this.onCloseMenu,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final hasLauncher = launcherItems.isNotEmpty;

    return Stack(
      children: [
        // Subtle dim backdrop when the floating launcher grid is open
        IgnorePointer(
          ignoring: !menuOpen,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            opacity: menuOpen ? 1 : 0,
            child: GestureDetector(
              onTap: onCloseMenu,
              behavior: HitTestBehavior.opaque,
              child: Container(
                color: Colors.black.withValues(alpha: 0.16),
              ),
            ),
          ),
        ),

        // Floating 4-Column Rounded-Square Launcher Grid Card (above the dock)
        if (hasLauncher)
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomSafe + 86,
            child: IgnorePointer(
              ignoring: !menuOpen,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                offset: menuOpen ? Offset.zero : const Offset(0, 0.10),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  scale: menuOpen ? 1.0 : 0.94,
                  alignment: Alignment.bottomCenter,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 190),
                    opacity: menuOpen ? 1 : 0,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                          decoration: BoxDecoration(
                            color: c.floatingSurface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: c.border, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.09),
                                blurRadius: 28,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: launcherItems.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 8,
                              childAspectRatio: 0.74,
                            ),
                            itemBuilder: (ctx, idx) {
                              final item = launcherItems[idx];
                              final selected = item.id == activeId;
                              return _LauncherGridTile(
                                item: item,
                                selected: selected,
                                isAr: isAr,
                                onTap: () {
                                  onSelect(item.id);
                                  onCloseMenu();
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Bottom Floating Row: Main Pill Dock + Detached Circular Menu/Close Button
        Positioned(
          left: 16,
          right: 16,
          bottom: bottomSafe + 16,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Row(
                children: [
                  // Floating Pill Navigation Bar
                  Expanded(
                    child: Container(
                      height: 58,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      decoration: BoxDecoration(
                        color: c.floatingSurface,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: c.border, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: dockItems.map((item) {
                          final selected = item.id == activeId && !menuOpen;
                          return Expanded(
                            flex: selected ? 2 : 1,
                            child: _DockTabButton(
                              item: item,
                              selected: selected,
                              isAr: isAr,
                              onTap: () {
                                if (menuOpen) onCloseMenu();
                                onSelect(item.id);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  if (hasLauncher) ...[
                    const SizedBox(width: 10),
                    // Detached Circular Action Button (morphs Grid <-> Close ×)
                    Material(
                      color: menuOpen ? c.accent : c.floatingSurface,
                      shape: CircleBorder(
                        side: BorderSide(
                          color: menuOpen ? c.accent : c.border,
                          width: 1,
                        ),
                      ),
                      elevation: 4,
                      shadowColor: Colors.black.withValues(alpha: 0.12),
                      child: InkWell(
                        onTap: onToggleMenu,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 56,
                          height: 56,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, anim) => RotationTransition(
                              turns: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                              child: FadeTransition(opacity: anim, child: child),
                            ),
                            child: Icon(
                              menuOpen
                                  ? Icons.close_rounded
                                  : Icons.grid_view_rounded,
                              key: ValueKey(menuOpen),
                              size: 24,
                              color: menuOpen ? c.accentFg : c.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DockTabButton extends StatelessWidget {
  final MobileDestination item;
  final bool selected;
  final bool isAr;
  final VoidCallback onTap;

  const _DockTabButton({
    required this.item,
    required this.selected,
    required this.isAr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected ? c.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.activeIcon : item.icon,
              size: 19,
              color: selected ? c.accentFg : c.inkMuted,
            ),
            if (selected) ...[
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label(isAr),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.accentFg,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LauncherGridTile extends StatelessWidget {
  final MobileDestination item;
  final bool selected;
  final bool isAr;
  final VoidCallback onTap;

  const _LauncherGridTile({
    required this.item,
    required this.selected,
    required this.isAr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.accent : c.tile,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? c.accent : c.border.withValues(alpha: 0.7),
              ),
            ),
            child: Icon(
              selected ? item.activeIcon : item.icon,
              size: 24,
              color: selected ? c.accentFg : c.ink,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            item.label(isAr),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              height: 1.15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? c.ink : c.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
