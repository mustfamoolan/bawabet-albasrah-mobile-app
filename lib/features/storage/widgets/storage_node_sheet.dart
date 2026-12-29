import 'package:flutter/material.dart';
import '../../../core/theme/arsif_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../models/storage_models.dart';
import '../providers/storage_providers.dart';

class StorageNodeSheet {
  static Future<void> show(
    BuildContext context, {
    required StorageNodeModel node,
    required bool isAr,
    required StorageViewMode viewMode,
    required bool Function(String) hasPermission,
    required VoidCallback onOpen,
    required VoidCallback onDownload,
    required VoidCallback onToggleStar,
    required VoidCallback onRename,
    required VoidCallback onDelete,
    required VoidCallback onRestore,
  }) {
    final c = context.arsif;
    final inTrash = viewMode == StorageViewMode.trash;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).padding.bottom;
        return Directionality(
          textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: EdgeInsets.fromLTRB(16, 12, 16, 18 + bottomInset),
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.tile,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.border),
                      ),
                      child: Icon(
                        node.isFolder
                            ? Icons.folder_rounded
                            : node.isPdf
                                ? Icons.picture_as_pdf_rounded
                                : Icons.insert_drive_file_rounded,
                        size: 20,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            node.isFolder
                                ? (isAr
                                    ? '${node.childrenCount} عنصر'
                                    : '${node.childrenCount} items')
                                : '${formatStorageBytes(node.sizeBytes)} • ${formatShortDate(node.updatedAt)}',
                            style: TextStyle(fontSize: 11.5, color: c.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: c.border),
                const SizedBox(height: 6),
                if (!inTrash)
                  _ActionTile(
                    icon: node.isFolder
                        ? Icons.folder_open_rounded
                        : Icons.visibility_rounded,
                    label: node.isFolder
                        ? (isAr ? 'فتح المجلد' : 'Open Folder')
                        : (isAr ? 'معاينة / فتح' : 'Preview / Open'),
                    onTap: () {
                      Navigator.pop(ctx);
                      onOpen();
                    },
                  ),
                if (!inTrash && !node.isFolder)
                  _ActionTile(
                    icon: Icons.download_rounded,
                    label: isAr ? 'تحميل الملف' : 'Download File',
                    onTap: () {
                      Navigator.pop(ctx);
                      onDownload();
                    },
                  ),
                if (!inTrash)
                  _ActionTile(
                    icon: node.isStarred
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    label: node.isStarred
                        ? (isAr ? 'إزالة من المفضلة' : 'Remove from Starred')
                        : (isAr ? 'إضافة للمفضلة' : 'Add to Starred'),
                    onTap: () {
                      Navigator.pop(ctx);
                      onToggleStar();
                    },
                  ),
                if (!inTrash &&
                    !node.isSystem &&
                    hasPermission('storage.update'))
                  _ActionTile(
                    icon: Icons.drive_file_rename_outline_rounded,
                    label: isAr ? 'إعادة تسمية' : 'Rename',
                    onTap: () {
                      Navigator.pop(ctx);
                      onRename();
                    },
                  ),
                if (!inTrash &&
                    !node.isSystem &&
                    hasPermission('storage.delete'))
                  _ActionTile(
                    icon: Icons.delete_outline_rounded,
                    label: isAr ? 'نقل إلى المهملات' : 'Move to Trash',
                    destructive: true,
                    onTap: () {
                      Navigator.pop(ctx);
                      onDelete();
                    },
                  ),
                if (inTrash && hasPermission('storage.manage'))
                  _ActionTile(
                    icon: Icons.restore_from_trash_rounded,
                    label: isAr ? 'استعادة من المهملات' : 'Restore',
                    onTap: () {
                      Navigator.pop(ctx);
                      onRestore();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool destructive;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    this.destructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final color = destructive ? c.danger : c.ink;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      leading: Icon(icon, size: 20, color: color),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      onTap: onTap,
    );
  }
}
