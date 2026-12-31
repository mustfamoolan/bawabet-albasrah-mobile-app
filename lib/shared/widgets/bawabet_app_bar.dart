import 'package:flutter/material.dart';
import '../../core/auth/auth_models.dart';
import '../../core/theme/arsif_tokens.dart';

/// Reusable circular user avatar that loads the user's real photo from
/// `user.avatarUrl` with automatic fallback to crisp initials.
class UserAvatar extends StatelessWidget {
  final AuthUser? user;
  final double size;

  const UserAvatar({
    super.key,
    required this.user,
    this.size = 36,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'B';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'.toUpperCase();
  }

  String? _resolvedAvatarUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return trimmed.startsWith('/') ? trimmed : '/$trimmed';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final displayName = user?.displayName ?? '';
    final url = _resolvedAvatarUrl(user?.avatarUrl ?? '');

    Widget fallback() => Center(
          child: Text(
            _initials(displayName),
            style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
        );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.panel,
        shape: BoxShape.circle,
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: url != null
          ? Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return fallback();
              },
            )
          : fallback(),
    );
  }
}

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
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final displayName = user?.displayName ?? '';

    return SafeArea(
      bottom: false,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: c.canvas,
          border: Border(bottom: BorderSide(color: c.border, width: 1)),
        ),
        child: Row(
          children: [
            // User Photo + Name Pill (tapping opens Account/Theme/Lang sheet)
            Expanded(
              child: InkWell(
                onTap: onAccountTap,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UserAvatar(user: user, size: 38),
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
