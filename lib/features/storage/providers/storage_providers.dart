import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_providers.dart';
import '../models/storage_models.dart';

enum StorageViewMode { all, starred, trash }

class StorageState {
  final int? parentId;
  final StorageViewMode viewMode;
  final String category; // all | pdf | document | spreadsheet | image | archive
  final String search;
  final StorageNodeModel? currentFolder;
  final List<StorageBreadcrumbModel> breadcrumbs;
  final List<StorageNodeModel> items;
  final int page;
  final int totalPages;
  final int total;
  final int foldersCount;
  final int filesCount;
  final int totalBytes;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  const StorageState({
    this.parentId,
    this.viewMode = StorageViewMode.all,
    this.category = 'all',
    this.search = '',
    this.currentFolder,
    this.breadcrumbs = const [],
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
    this.total = 0,
    this.foldersCount = 0,
    this.filesCount = 0,
    this.totalBytes = 0,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
  });

  bool get hasMore => page < totalPages;

  StorageState copyWith({
    int? parentId,
    bool clearParent = false,
    StorageViewMode? viewMode,
    String? category,
    String? search,
    StorageNodeModel? currentFolder,
    bool clearCurrentFolder = false,
    List<StorageBreadcrumbModel>? breadcrumbs,
    List<StorageNodeModel>? items,
    int? page,
    int? totalPages,
    int? total,
    int? foldersCount,
    int? filesCount,
    int? totalBytes,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
  }) {
    return StorageState(
      parentId: clearParent ? null : (parentId ?? this.parentId),
      viewMode: viewMode ?? this.viewMode,
      category: category ?? this.category,
      search: search ?? this.search,
      currentFolder:
          clearCurrentFolder ? null : (currentFolder ?? this.currentFolder),
      breadcrumbs: breadcrumbs ?? this.breadcrumbs,
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
      foldersCount: foldersCount ?? this.foldersCount,
      filesCount: filesCount ?? this.filesCount,
      totalBytes: totalBytes ?? this.totalBytes,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class StorageNotifier extends Notifier<StorageState> {
  static const int _pageSize = 30;
  int _reqSeq = 0;

  @override
  StorageState build() {
    ref.listen<int>(topicRevisionProvider('storage.changed'), (_, _) {
      refresh(silent: true);
    });
    Future.microtask(() => _load(reset: true));
    return const StorageState();
  }

  String _cacheKey(StorageState s) =>
      'storage:browse:${s.parentId ?? 0}:${s.viewMode.name}:${s.category}:${s.search.trim()}';

  Future<void> _load({bool reset = true, bool silent = false}) async {
    final reqId = ++_reqSeq;
    final api = ref.read(apiClientProvider);
    final cache = ref.read(cacheStoreProvider);
    final targetPage = reset ? 1 : state.page + 1;
    final key = _cacheKey(state);

    if (reset && !silent) {
      final cached = await cache.get<Map<String, dynamic>>(key);
      if (reqId != _reqSeq) return;
      if (cached != null) {
        final parsed = StorageBrowseResult.fromJson(cached);
        state = state.copyWith(
          currentFolder: parsed.currentFolder,
          clearCurrentFolder: parsed.currentFolder == null,
          breadcrumbs: parsed.breadcrumbs,
          items: parsed.items,
          page: parsed.page,
          totalPages: parsed.totalPages,
          total: parsed.total,
          foldersCount: parsed.foldersCount,
          filesCount: parsed.filesCount,
          totalBytes: parsed.totalBytes,
          isLoading: false,
          clearError: true,
        );
      } else {
        state = state.copyWith(isLoading: true, clearError: true);
      }
    } else if (!reset) {
      if (!state.hasMore || state.isLoadingMore) return;
      state = state.copyWith(isLoadingMore: true, clearError: true);
    }

    try {
      final q = <String, String>{
        'page': '$targetPage',
        'page_size': '$_pageSize',
        'sort_by': 'name',
        'sort_dir': 'asc',
      };
      if (state.viewMode == StorageViewMode.starred) {
        q['starred'] = 'true';
      } else if (state.viewMode == StorageViewMode.trash) {
        q['trash'] = 'true';
      } else if (state.parentId != null) {
        q['parent_id'] = '${state.parentId}';
      }
      if (state.category != 'all') {
        q['category'] = state.category;
      }
      if (state.search.trim().isNotEmpty) {
        q['search'] = state.search.trim();
      }

      final json = await api.getJson('/storage/browse', query: q);
      if (reqId != _reqSeq) return;

      final parsed = StorageBrowseResult.fromJson(json);
      if (reset) {
        await cache.set(key, json);
      }

      state = state.copyWith(
        currentFolder: parsed.currentFolder,
        clearCurrentFolder: parsed.currentFolder == null,
        breadcrumbs: parsed.breadcrumbs,
        items: reset ? parsed.items : [...state.items, ...parsed.items],
        page: parsed.page,
        totalPages: parsed.totalPages,
        total: parsed.total,
        foldersCount: parsed.foldersCount,
        filesCount: parsed.filesCount,
        totalBytes: parsed.totalBytes,
        isLoading: false,
        isLoadingMore: false,
        clearError: true,
      );

      // Background-prefetch top subfolders so tapping them opens in 0ms
      if (reset &&
          !silent &&
          state.viewMode == StorageViewMode.all &&
          state.category == 'all' &&
          state.search.trim().isEmpty) {
        _prefetchSubfolders(parsed.items, reqId);
      }
    } catch (e) {
      if (reqId != _reqSeq) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh({bool silent = false}) =>
      _load(reset: true, silent: silent);

  Future<void> _prefetchSubfolders(
    List<StorageNodeModel> items,
    int ownerReqId,
  ) async {
    final api = ref.read(apiClientProvider);
    final cache = ref.read(cacheStoreProvider);
    final folders = items.where((it) => it.isFolder).take(5);
    for (final f in folders) {
      if (ownerReqId != _reqSeq) return;
      final subKey = 'storage:browse:${f.id}:all:all:';
      final existing = await cache.get<Map<String, dynamic>>(subKey);
      if (existing != null) continue;
      try {
        final json = await api.getJson(
          '/storage/browse',
          query: {
            'page': '1',
            'page_size': '$_pageSize',
            'sort_by': 'name',
            'sort_dir': 'asc',
            'parent_id': '${f.id}',
          },
        );
        await cache.set(subKey, json);
      } catch (_) {
        // Ignore background prefetch errors
      }
    }
  }

  Future<void> loadMore() => _load(reset: false);

  void openFolder(int? folderId) {
    state = state.copyWith(
      parentId: folderId,
      clearParent: folderId == null,
      viewMode: StorageViewMode.all,
      items: const [],
      total: 0,
      totalBytes: 0,
    );
    _load(reset: true);
  }

  bool goUp() {
    if (state.viewMode != StorageViewMode.all) {
      setViewMode(StorageViewMode.all);
      return true;
    }
    if (state.parentId == null) return false;
    final crumbs = state.breadcrumbs;
    if (crumbs.length >= 2) {
      openFolder(crumbs[crumbs.length - 2].id);
    } else {
      openFolder(null);
    }
    return true;
  }

  void setViewMode(StorageViewMode mode) {
    if (state.viewMode == mode) return;
    state = state.copyWith(
      viewMode: mode,
      clearParent: mode != StorageViewMode.all,
      items: const [],
    );
    _load(reset: true);
  }

  void setCategory(String cat) {
    if (state.category == cat) return;
    state = state.copyWith(category: cat, items: const []);
    _load(reset: true);
  }

  void setSearch(String query) {
    if (state.search == query) return;
    state = state.copyWith(search: query);
    _load(reset: true);
  }

  Future<void> toggleStar(StorageNodeModel node) async {
    final nextStar = !node.isStarred;
    state = state.copyWith(
      items: state.items
          .map((it) => it.id == node.id ? it.copyWith(isStarred: nextStar) : it)
          .toList(),
    );
    try {
      await ref.read(apiClientProvider).patchJson(
        '/storage/nodes/${node.id}',
        body: {'is_starred': nextStar},
      );
      ref.read(cacheStoreProvider).invalidatePrefix('storage');
    } catch (e) {
      // Revert on failure
      state = state.copyWith(
        items: state.items
            .map((it) =>
                it.id == node.id ? it.copyWith(isStarred: node.isStarred) : it)
            .toList(),
      );
      rethrow;
    }
  }

  Future<void> createFolder(String name) async {
    await ref.read(apiClientProvider).postJson(
      '/storage/folders',
      body: {
        'name': name.trim(),
        if (state.parentId != null) 'parent_id': state.parentId,
      },
    );
    ref.read(cacheStoreProvider).invalidatePrefix('storage');
    await refresh(silent: true);
  }

  Future<void> renameNode(StorageNodeModel node, String newName) async {
    await ref.read(apiClientProvider).patchJson(
      '/storage/nodes/${node.id}',
      body: {'name': newName.trim()},
    );
    ref.read(cacheStoreProvider).invalidatePrefix('storage');
    await refresh(silent: true);
  }

  Future<void> deleteNode(StorageNodeModel node) async {
    await ref.read(apiClientProvider).deleteJson('/storage/nodes/${node.id}');
    ref.read(cacheStoreProvider).invalidatePrefix('storage');
    await refresh(silent: true);
  }

  Future<void> restoreNode(StorageNodeModel node) async {
    await ref
        .read(apiClientProvider)
        .postJson('/storage/nodes/${node.id}/restore');
    ref.read(cacheStoreProvider).invalidatePrefix('storage');
    await refresh(silent: true);
  }

  Future<Uint8List> fetchFileBytes(int nodeId) {
    return ref.read(apiClientProvider).getBytes('/storage/nodes/$nodeId/download');
  }

  Future<Uint8List> fetchPreviewPdfBytes(int nodeId) {
    return ref
        .read(apiClientProvider)
        .getBytes('/storage/nodes/$nodeId/preview-pdf');
  }
}

final storageProvider = NotifierProvider<StorageNotifier, StorageState>(
  StorageNotifier.new,
);
