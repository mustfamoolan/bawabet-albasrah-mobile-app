import 'package:flutter/material.dart';
import '../../core/auth/auth_models.dart';
import '../../core/theme/arsif_tokens.dart';

/// Ultra-clean minimal Top App Bar: ONLY user identity + notifications button.
class BawabetAppBar extends StatelessWidget implements PreferredSizeWidget {
  final AuthUser? user;
  final String? activePageLabel;
  final VoidCallback onAccountTap;
  final VoidCallback onNotificationsTap;
  final int unreadCount;

  const BawabetAppBar({
    super.key,
    required this.user,
    this.activePageLabel,
    required this.onAccountTap,
    required this.onNotificationsTap,
    this.unreadCount = 0,
  });

  @override
  Size get preferredSize => const Size.fromHeight(62);

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'B';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final displayName = user?.displayName ?? '';

    return SafeArea(
      bottom: false,
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.canvas,
          border: Border(bottom: BorderSide(color: c.border, width: 1)),
        ),
        child: Row(
          children: [
            // User Name + Compact Avatar Pill (tapping opens Account/Theme/Lang sheet)
            Expanded(
              child: InkWell(
                onTap: onAccountTap,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.panel,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.border),
                        ),
                        child: Text(
                          _initials(displayName),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                                height: 1.15,
                              ),
                            ),
                            if (activePageLabel != null &&
                                activePageLabel!.isNotEmpty)
                              Text(
                                activePageLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: c.inkMuted,
                                  height: 1.2,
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

            // Notifications Button (only action on the opposite side)
            Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: c.panel,
                  shape: CircleBorder(side: BorderSide(color: c.border)),
                  child: InkWell(
                    onTap: onNotificationsTap,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.notifications_none_rounded,
                        size: 21,
                        color: c.ink,
                      ),
                    ),
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: c.danger,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
