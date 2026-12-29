import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/arsif_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/web_file_opener.dart';
import '../../../shared/widgets/in_app_pdf_viewer.dart';
import '../models/storage_models.dart';
import '../providers/storage_providers.dart';
import '../widgets/storage_node_sheet.dart';

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final max = _scrollCtrl.position.maxScrollExtent;
    if (_scrollCtrl.position.pixels >= max - 220) {
      ref.read(storageProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        ref.read(storageProvider.notifier).setSearch(val);
      }
    });
  }

  void _snack(String msg, {bool err = false}) {
    if (!mounted) return;
    final c = context.arsif;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: err ? c.danger : c.accent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openNode(StorageNodeModel node, bool isAr, bool isDark) async {
    final notifier = ref.read(storageProvider.notifier);
    if (node.isFolder) {
      notifier.openFolder(node.id);
      return;
    }

    try {
      if (node.isPdf) {
        final bytes = await notifier.fetchFileBytes(node.id);
        if (!mounted) return;
        await InAppPdfViewer.show(
          context: context,
          title: node.name,
          fileName: node.name,
          bytes: bytes,
          isAr: isAr,
          isDark: isDark,
        );
      } else if (node.isDocx) {
        final bytes = await notifier.fetchPreviewPdfBytes(node.id);
        if (!mounted) return;
        await InAppPdfViewer.show(
          context: context,
          title: node.name,
          fileName: '${node.name}.pdf',
          bytes: bytes,
          isAr: isAr,
          isDark: isDark,
        );
      } else if (node.isImage) {
        final bytes = await notifier.fetchFileBytes(node.id);
        if (!mounted) return;
        await _showImagePreview(node.name, bytes);
      } else {
        await _downloadNode(node, isAr);
      }
    } catch (e) {
      _snack(e.toString(), err: true);
    }
  }

  Future<void> _downloadNode(StorageNodeModel node, bool isAr) async {
    try {
      final bytes =
          await ref.read(storageProvider.notifier).fetchFileBytes(node.id);
      WebFileOpener.openOrDownload(
        bytes: bytes,
        fileName: node.name,
        mimeType:
            node.mimeType.isNotEmpty ? node.mimeType : 'application/octet-stream',
      );
      _snack(
        isAr
            ? 'تم تجهيز الملف (${formatStorageBytes(bytes.length)})'
            : 'Ready (${formatStorageBytes(bytes.length)})',
      );
    } catch (e) {
      _snack(e.toString(), err: true);
    }
  }

  Future<void> _showImagePreview(String title, Uint8List bytes) {
    final c = context.arsif;
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: c.floatingSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: InteractiveViewer(
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _promptCreateFolder(bool isAr) async {
    final ctrl = TextEditingController();
    final c = context.arsif;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.floatingSurface,
        title: Text(isAr ? 'مجلد جديد' : 'New Folder'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isAr ? 'اسم المجلد...' : 'Folder name...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(isAr ? 'إنشاء' : 'Create'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      await ref.read(storageProvider.notifier).createFolder(name);
      _snack(isAr ? 'تم إنشاء المجلد' : 'Folder created');
    } catch (e) {
      _snack(e.toString(), err: true);
    }
  }

  Future<void> _promptRename(StorageNodeModel node, bool isAr) async {
    final ctrl = TextEditingController(text: node.name);
    final c = context.arsif;
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.floatingSurface,
        title: Text(isAr ? 'إعادة تسمية' : 'Rename'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || newName == node.name) return;
    try {
      await ref.read(storageProvider.notifier).renameNode(node, newName);
      _snack(isAr ? 'تم التعديل' : 'Renamed');
    } catch (e) {
      _snack(e.toString(), err: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final appSettings = ref.watch(appSettingsProvider);
    final isAr = appSettings.isAr;
    final isDark = appSettings.isDark;
    final auth = ref.watch(authProvider);
    final st = ref.watch(storageProvider);
    final notifier = ref.read(storageProvider.notifier);

    final canUpload = auth.hasPermission('storage.upload');
    final canTrash = auth.hasPermission('storage.delete');

    return Column(
      children: [
        // Top Search + View Mode + Category Filters
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: c.panel,
            border: Border(bottom: BorderSide(color: c.border, width: 1)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        style: TextStyle(fontSize: 13, color: c.ink),
                        decoration: InputDecoration(
                          hintText: isAr
                              ? 'ابحث في الأرشيف...'
                              : 'Search archive...',
                          hintStyle:
                              TextStyle(fontSize: 12.5, color: c.inkMuted),
                          prefixIcon: Icon(Icons.search_rounded,
                              size: 19, color: c.inkMuted),
                          filled: true,
                          fillColor: c.canvas,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: c.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: c.border),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (canUpload && st.viewMode == StorageViewMode.all) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 40,
                      child: FilledButton.icon(
                        onPressed: () => _promptCreateFolder(isAr),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: c.accent,
                          foregroundColor: c.accentFg,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.create_new_folder_outlined,
                            size: 18),
                        label: Text(
                          isAr ? 'مجلد' : 'Folder',
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              // View Mode & Category Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: isAr ? 'الكل' : 'All',
                      selected: st.viewMode == StorageViewMode.all &&
                          st.category == 'all',
                      onTap: () {
                        notifier.setViewMode(StorageViewMode.all);
                        notifier.setCategory('all');
                      },
                    ),
                    const SizedBox(width: 6),
                    _FilterChip(
                      label: isAr ? 'المفضلة' : 'Starred',
                      icon: Icons.star_rounded,
                      selected: st.viewMode == StorageViewMode.starred,
                      onTap: () => notifier.setViewMode(StorageViewMode.starred),
                    ),
                    if (canTrash) ...[
                      const SizedBox(width: 6),
                      _FilterChip(
                        label: isAr ? 'المهملات' : 'Trash',
                        icon: Icons.delete_outline_rounded,
                        selected: st.viewMode == StorageViewMode.trash,
                        onTap: () => notifier.setViewMode(StorageViewMode.trash),
                      ),
                    ],
                    const SizedBox(width: 10),
                    for (final cat in const [
                      ('pdf', 'PDF', 'PDF'),
                      ('document', 'مستندات', 'Docs'),
                      ('spreadsheet', 'إكسل', 'Excel'),
                      ('image', 'صور', 'Images'),
                    ]) ...[
                      _FilterChip(
                        label: isAr ? cat.$2 : cat.$3,
                        selected: st.category == cat.$1,
                        onTap: () => notifier.setCategory(
                          st.category == cat.$1 ? 'all' : cat.$1,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // Breadcrumbs + Folder Summary Bar
        if (st.viewMode == StorageViewMode.all)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: c.canvas,
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                if (st.parentId != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: InkWell(
                      onTap: () => notifier.goUp(),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: c.panel,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: c.border),
                        ),
                        child: Icon(
                          isAr
                              ? Icons.arrow_forward_rounded
                              : Icons.arrow_back_rounded,
                          size: 16,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => notifier.openFolder(null),
                          child: Text(
                            isAr ? 'الأرشيف' : 'Archive',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: st.parentId == null
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: st.parentId == null ? c.ink : c.inkMuted,
                            ),
                          ),
                        ),
                        for (int i = 0; i < st.breadcrumbs.length; i++)
                          if (!(i == 0 &&
                              st.breadcrumbs[i].name.trim().toLowerCase() ==
                                  'root')) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                isAr
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 16,
                                color: c.inkMuted,
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  notifier.openFolder(st.breadcrumbs[i].id),
                              child: Text(
                                st.breadcrumbs[i].name,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: i == st.breadcrumbs.length - 1
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: i == st.breadcrumbs.length - 1
                                      ? c.ink
                                      : c.inkMuted,
                                ),
                              ),
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${st.total} • ${formatStorageBytes(st.totalBytes)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.inkMuted,
                  ),
                ),
              ],
            ),
          ),

        // Main List
        Expanded(
          child: st.isLoading && st.items.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : st.error != null && st.items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.error_outline_rounded,
                                size: 36, color: c.danger),
                            const SizedBox(height: 8),
                            Text(
                              st.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: c.inkMuted),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () => notifier.refresh(),
                              child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : st.items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.folder_open_rounded,
                                  size: 44, color: c.inkMuted),
                              const SizedBox(height: 8),
                              Text(
                                isAr
                                    ? 'لا توجد ملفات أو مجلدات هنا'
                                    : 'No files or folders here',
                                style:
                                    TextStyle(fontSize: 13.5, color: c.inkMuted),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => notifier.refresh(),
                          child: ListView.separated(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 110),
                            itemCount:
                                st.items.length + (st.isLoadingMore ? 1 : 0),
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (ctx, idx) {
                              if (idx >= st.items.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2)),
                                );
                              }
                              final node = st.items[idx];
                              return _StorageNodeCard(
                                node: node,
                                isAr: isAr,
                                onTap: () => _openNode(node, isAr, isDark),
                                onStar: () async {
                                  try {
                                    await notifier.toggleStar(node);
                                  } catch (e) {
                                    _snack(e.toString(), err: true);
                                  }
                                },
                                onMore: () {
                                  StorageNodeSheet.show(
                                    context,
                                    node: node,
                                    isAr: isAr,
                                    viewMode: st.viewMode,
                                    hasPermission: auth.hasPermission,
                                    onOpen: () => _openNode(node, isAr, isDark),
                                    onDownload: () => _downloadNode(node, isAr),
                                    onToggleStar: () async {
                                      try {
                                        await notifier.toggleStar(node);
                                      } catch (e) {
                                        _snack(e.toString(), err: true);
                                      }
                                    },
                                    onRename: () => _promptRename(node, isAr),
                                    onDelete: () async {
                                      try {
                                        await notifier.deleteNode(node);
                                        _snack(isAr
                                            ? 'تم النقل للمهملات'
                                            : 'Moved to trash');
                                      } catch (e) {
                                        _snack(e.toString(), err: true);
                                      }
                                    },
                                    onRestore: () async {
                                      try {
                                        await notifier.restoreNode(node);
                                        _snack(isAr
                                            ? 'تمت الاستعادة'
                                            : 'Restored');
                                      } catch (e) {
                                        _snack(e.toString(), err: true);
                                      }
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.canvas,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? c.accent : c.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: selected ? c.accentFg : c.inkMuted),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? c.accentFg : c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageNodeCard extends StatelessWidget {
  final StorageNodeModel node;
  final bool isAr;
  final VoidCallback onTap;
  final VoidCallback onStar;
  final VoidCallback onMore;

  const _StorageNodeCard({
    required this.node,
    required this.isAr,
    required this.onTap,
    required this.onStar,
    required this.onMore,
  });

  (IconData, Color) _iconSpec(ArsifTokens c) {
    if (node.isFolder) return (Icons.folder_rounded, const Color(0xFFD97706));
    if (node.isPdf) return (Icons.picture_as_pdf_rounded, const Color(0xFFDC2626));
    if (node.isDocx) return (Icons.description_rounded, const Color(0xFF2563EB));
    if (node.category == 'spreadsheet') {
      return (Icons.table_chart_rounded, const Color(0xFF16A34A));
    }
    if (node.isImage) return (Icons.image_rounded, const Color(0xFF7C3AED));
    return (Icons.insert_drive_file_rounded, c.inkMuted);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final (iconData, iconColor) = _iconSpec(c);

    return Material(
      color: c.floatingSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        onLongPress: onMore,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(iconData, size: 21, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        if (node.isSystem)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 4),
                            child: Icon(Icons.lock_outline_rounded,
                                size: 14, color: c.inkMuted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      node.isFolder
                          ? (isAr
                              ? '${node.childrenCount} عنصر • ${formatShortDate(node.updatedAt)}'
                              : '${node.childrenCount} items • ${formatShortDate(node.updatedAt)}')
                          : '${formatStorageBytes(node.sizeBytes)} • ${formatShortDate(node.updatedAt)}',
                      style: TextStyle(fontSize: 11.5, color: c.inkMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onStar,
                icon: Icon(
                  node.isStarred
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color: node.isStarred ? const Color(0xFFF59E0B) : c.inkMuted,
                ),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: onMore,
                icon: Icon(Icons.more_vert_rounded, size: 20, color: c.inkMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
