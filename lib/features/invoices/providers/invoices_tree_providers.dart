import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_providers.dart';
import '../models/invoices_tree_models.dart';

// ---------------------------------------------------------------------------
// 1. Level 1: Infinite-Scroll Contracts Tree Provider (SWR Cached + Live SSE)
// ---------------------------------------------------------------------------
class ContractsTreeState {
  final List<ContractModel> items;
  final int page;
  final int totalPages;
  final int total;
  final String search;
  final String status; // all | active | new | draft | closed
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  const ContractsTreeState({
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
    this.total = 0,
    this.search = '',
    this.status = 'all',
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
  });

  bool get hasMore => page < totalPages;

  ContractsTreeState copyWith({
    List<ContractModel>? items,
    int? page,
    int? totalPages,
    int? total,
    String? search,
    String? status,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
  }) {
    return ContractsTreeState(
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
      search: search ?? this.search,
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ContractsTreeNotifier extends Notifier<ContractsTreeState> {
  static const int _pageSize = 20;
  int _requestSeq = 0;

  @override
  ContractsTreeState build() {
    // Live SSE auto-refresh whenever contracts, call-offs, or invoices mutate
    ref.listen<int>(topicRevisionProvider('contracts.changed'), (_, _) {
      refresh(silent: true);
    });
    ref.listen<int>(topicRevisionProvider('call_offs.changed'), (_, _) {
      refresh(silent: true);
    });
    ref.listen<int>(topicRevisionProvider('invoices.changed'), (_, _) {
      refresh(silent: true);
    });

    Future.microtask(() => _loadPage1(useCacheFirst: true));
    return const ContractsTreeState(isLoading: true);
  }

  String _cacheKey(String search, String status) =>
      'contracts:tree:p1:${status.toLowerCase()}:${search.trim().toLowerCase()}';

  Future<void> setSearch(String value) async {
    final next = value.trim();
    if (next == state.search) return;
    state = state.copyWith(search: next, isLoading: true, clearError: true);
    await _loadPage1(useCacheFirst: true);
  }

  Future<void> setStatus(String value) async {
    if (value == state.status) return;
    state = state.copyWith(status: value, isLoading: true, clearError: true);
    await _loadPage1(useCacheFirst: true);
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent && state.items.isEmpty) {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    await _loadPage1(useCacheFirst: false);
  }

  Future<void> _loadPage1({required bool useCacheFirst}) async {
    final seq = ++_requestSeq;
    final search = state.search;
    final status = state.status;
    final cache = ref.read(cacheStoreProvider);
    final key = _cacheKey(search, status);

    // 0ms SWR Cache Hit
    if (useCacheFirst) {
      final cached = await cache.get<Map<String, dynamic>>(
        key,
        maxAge: const Duration(minutes: 10),
        decoder: (raw) => Map<String, dynamic>.from(raw as Map),
      );
      if (cached != null && seq == _requestSeq) {
        final parsed = _parsePage(cached);
        state = state.copyWith(
          items: parsed.items,
          page: parsed.page,
          totalPages: parsed.totalPages,
          total: parsed.total,
          isLoading: false,
          clearError: true,
        );
      }
    }

    // Revalidate from network
    try {
      final api = ref.read(apiClientProvider);
      final raw = await api.getJson('/contracts', query: {
        'page': '1',
        'page_size': '$_pageSize',
        if (search.isNotEmpty) 'search': search,
        if (status != 'all') 'status': status,
      });
      if (seq != _requestSeq) return;

      await cache.set(key, raw);
      final parsed = _parsePage(raw);
      state = state.copyWith(
        items: parsed.items,
        page: parsed.page,
        totalPages: parsed.totalPages,
        total: parsed.total,
        isLoading: false,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (e) {
      if (seq != _requestSeq) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: e.toString(),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final nextPage = state.page + 1;
    final seq = _requestSeq;
    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final api = ref.read(apiClientProvider);
      final raw = await api.getJson('/contracts', query: {
        'page': '$nextPage',
        'page_size': '$_pageSize',
        if (state.search.isNotEmpty) 'search': state.search,
        if (state.status != 'all') 'status': state.status,
      });
      if (seq != _requestSeq) return;

      final parsed = _parsePage(raw);
      final existingIds = state.items.map((e) => e.id).toSet();
      final merged = [
        ...state.items,
        ...parsed.items.where((e) => !existingIds.contains(e.id)),
      ];
      state = state.copyWith(
        items: merged,
        page: parsed.page,
        totalPages: parsed.totalPages,
        total: parsed.total,
        isLoadingMore: false,
      );
    } catch (e) {
      if (seq != _requestSeq) return;
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  ({List<ContractModel> items, int page, int totalPages, int total}) _parsePage(
    Map<String, dynamic> raw,
  ) {
    final list = ((raw['items'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ContractModel.fromJson)
        .toList();
    final page = (raw['page'] as num?)?.toInt() ?? 1;
    final totalPages = (raw['total_pages'] as num?)?.toInt() ?? 1;
    final total = (raw['total'] as num?)?.toInt() ?? list.length;
    return (items: list, page: page, totalPages: totalPages, total: total);
  }
}

final contractsTreeProvider =
    NotifierProvider<ContractsTreeNotifier, ContractsTreeState>(
  ContractsTreeNotifier.new,
);

// ---------------------------------------------------------------------------
// 2. Level 2: Lazy-Loaded Call-Offs under a Contract (SWR Cached + Live SSE)
// ---------------------------------------------------------------------------
final contractCallOffsProvider =
    FutureProvider.family<List<CallOffModel>, int>((ref, contractId) async {
  ref.watch(topicRevisionProvider('call_offs.changed'));
  ref.watch(topicRevisionProvider('invoices.changed'));

  final cache = ref.read(cacheStoreProvider);
  final key = 'call_offs:by_contract:$contractId';

  final api = ref.read(apiClientProvider);
  try {
    final raw = await api.getJson('/contracts/$contractId/call-offs');
    await cache.set(key, raw);
    return ((raw['items'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CallOffModel.fromJson)
        .toList();
  } catch (e) {
    final cached = await cache.get<Map<String, dynamic>>(
      key,
      decoder: (raw) => Map<String, dynamic>.from(raw as Map),
    );
    if (cached != null) {
      return ((cached['items'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CallOffModel.fromJson)
          .toList();
    }
    rethrow;
  }
});

// ---------------------------------------------------------------------------
// 3. Level 3: Lazy-Loaded Paginated Invoices under a Call-Off (Infinite Load)
// ---------------------------------------------------------------------------
class CallOffInvoicesState {
  final List<InvoiceModel> items;
  final int page;
  final int totalPages;
  final int total;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  const CallOffInvoicesState({
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
    this.total = 0,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
  });

  bool get hasMore => page < totalPages;

  CallOffInvoicesState copyWith({
    List<InvoiceModel>? items,
    int? page,
    int? totalPages,
    int? total,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
  }) {
    return CallOffInvoicesState(
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CallOffInvoicesNotifier extends Notifier<CallOffInvoicesState> {
  static const int _pageSize = 20;
  final int callOffId;

  CallOffInvoicesNotifier(this.callOffId);

  @override
  CallOffInvoicesState build() {
    ref.listen<int>(topicRevisionProvider('invoices.changed'), (_, _) {
      _loadFirstPage(useCacheFirst: false);
    });
    Future.microtask(() => _loadFirstPage(useCacheFirst: true));
    return const CallOffInvoicesState(isLoading: true);
  }

  String get _cacheKey => 'invoices:by_call_off:$callOffId:p1';

  Future<void> _loadFirstPage({required bool useCacheFirst}) async {
    final cache = ref.read(cacheStoreProvider);
    if (useCacheFirst) {
      final cached = await cache.get<Map<String, dynamic>>(
        _cacheKey,
        maxAge: const Duration(minutes: 10),
        decoder: (raw) => Map<String, dynamic>.from(raw as Map),
      );
      if (cached != null) {
        final parsed = _parse(cached);
        state = state.copyWith(
          items: parsed.items,
          page: parsed.page,
          totalPages: parsed.totalPages,
          total: parsed.total,
          isLoading: false,
          clearError: true,
        );
      }
    }

    try {
      final api = ref.read(apiClientProvider);
      final raw = await api.getJson('/invoices', query: {
        'call_off_id': '$callOffId',
        'page': '1',
        'page_size': '$_pageSize',
      });
      await cache.set(_cacheKey, raw);
      final parsed = _parse(raw);
      state = state.copyWith(
        items: parsed.items,
        page: parsed.page,
        totalPages: parsed.totalPages,
        total: parsed.total,
        isLoading: false,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: e.toString(),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final api = ref.read(apiClientProvider);
      final raw = await api.getJson('/invoices', query: {
        'call_off_id': '$callOffId',
        'page': '${state.page + 1}',
        'page_size': '$_pageSize',
      });
      final parsed = _parse(raw);
      final existing = state.items.map((e) => e.id).toSet();
      state = state.copyWith(
        items: [
          ...state.items,
          ...parsed.items.where((e) => !existing.contains(e.id)),
        ],
        page: parsed.page,
        totalPages: parsed.totalPages,
        total: parsed.total,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  ({List<InvoiceModel> items, int page, int totalPages, int total}) _parse(
    Map<String, dynamic> raw,
  ) {
    final list = ((raw['items'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(InvoiceModel.fromJson)
        .toList();
    return (
      items: list,
      page: (raw['page'] as num?)?.toInt() ?? 1,
      totalPages: (raw['total_pages'] as num?)?.toInt() ?? 1,
      total: (raw['total'] as num?)?.toInt() ?? list.length,
    );
  }
}

final callOffInvoicesProvider = NotifierProvider.family<
    CallOffInvoicesNotifier, CallOffInvoicesState, int>(
  CallOffInvoicesNotifier.new,
);

// ---------------------------------------------------------------------------
// 4. Level 4: Invoice Detail & Preview Provider (SWR Cached + Live SSE)
// ---------------------------------------------------------------------------
final invoiceDetailProvider =
    FutureProvider.family<InvoiceDetailModel, int>((ref, invoiceId) async {
  ref.watch(topicRevisionProvider('invoices.changed'));

  final cache = ref.read(cacheStoreProvider);
  final key = 'invoices:detail:$invoiceId';
  final api = ref.read(apiClientProvider);

  try {
    final raw = await api.getJson('/invoices/$invoiceId');
    await cache.set(key, raw);
    return InvoiceDetailModel.fromJson(raw);
  } catch (e) {
    final cached = await cache.get<Map<String, dynamic>>(
      key,
      decoder: (raw) => Map<String, dynamic>.from(raw as Map),
    );
    if (cached != null) {
      return InvoiceDetailModel.fromJson(cached);
    }
    rethrow;
  }
});

// ---------------------------------------------------------------------------
// 5. In-Memory PDF Bytes Cache (0ms repeat opens, auto-invalidated by SSE)
// ---------------------------------------------------------------------------
final _pdfBytesMemoryCache = <String, Uint8List>{};

final invoicePdfBytesProvider =
    FutureProvider.family<Uint8List, int>((ref, invoiceId) async {
  final rev = ref.watch(topicRevisionProvider('invoices.changed'));
  final cacheKey = '$invoiceId:$rev';

  final hit = _pdfBytesMemoryCache[cacheKey];
  if (hit != null) return hit;

  final bytes = await ref
      .read(apiClientProvider)
      .getBytes('/invoices/$invoiceId/export-pdf');

  // Keep memory footprint bounded (max 15 recent PDFs)
  if (_pdfBytesMemoryCache.length >= 15) {
    _pdfBytesMemoryCache.remove(_pdfBytesMemoryCache.keys.first);
  }
  _pdfBytesMemoryCache[cacheKey] = bytes;
  return bytes;
});
