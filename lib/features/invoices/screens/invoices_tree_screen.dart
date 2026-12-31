import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/arsif_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../models/invoices_tree_models.dart';
import '../providers/invoices_tree_providers.dart';
import '../widgets/invoice_detail_sheet.dart';

/// Expandable 3-Level Mobile Tree Screen:
/// Level 1: Contracts (Infinite Scroll + SWR Cache + Live SSE)
/// Level 2: Call-Offs under expanded Contract (Lazy-Loaded + Progress Bar)
/// Level 3: Invoices under expanded Call-Off (Lazy-Loaded + Load More + Preview Sheet)
class InvoicesTreeScreen extends ConsumerStatefulWidget {
  const InvoicesTreeScreen({super.key});

  @override
  ConsumerState<InvoicesTreeScreen> createState() => _InvoicesTreeScreenState();
}

class _InvoicesTreeScreenState extends ConsumerState<InvoicesTreeScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  final Set<int> _expandedContracts = {};
  final Set<int> _expandedCallOffs = {};

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels >= pos.maxScrollExtent - 260) {
      ref.read(contractsTreeProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        ref.read(contractsTreeProvider.notifier).setSearch(value);
      }
    });
  }

  void _toggleContract(int id) {
    setState(() {
      if (_expandedContracts.contains(id)) {
        _expandedContracts.remove(id);
      } else {
        _expandedContracts.add(id);
      }
    });
  }

  void _toggleCallOff(int id) {
    setState(() {
      if (_expandedCallOffs.contains(id)) {
        _expandedCallOffs.remove(id);
      } else {
        _expandedCallOffs.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final state = ref.watch(contractsTreeProvider);

    final statuses = [
      ('all', isAr ? 'الكل' : 'All'),
      ('active', isAr ? 'ساري' : 'Active'),
      ('new', isAr ? 'جديد' : 'New'),
      ('draft', isAr ? 'مسودة' : 'Draft'),
      ('closed', isAr ? 'مغلق' : 'Closed'),
    ];

    return Column(
      children: [
        // Compact Search & Filter Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: isAr ? 'بحث برقم العقد أو العميل...' : 'Search contract or client...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: c.inkMuted),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            ref.read(contractsTreeProvider.notifier).setSearch('');
                            setState(() {});
                          },
                          icon: Icon(Icons.close_rounded, size: 18, color: c.inkMuted),
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: statuses.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final (code, label) = statuses[i];
                    final active = state.status == code;
                    return GestureDetector(
                      onTap: () =>
                          ref.read(contractsTreeProvider.notifier).setStatus(code),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active ? c.accent : c.panel,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: active ? c.accent : c.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active ? c.accentFg : c.inkMuted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Main Infinite-Scroll Tree List
        Expanded(
          child: RefreshIndicator(
            color: c.ink,
            backgroundColor: c.floatingSurface,
            onRefresh: () =>
                ref.read(contractsTreeProvider.notifier).refresh(silent: false),
            child: _buildBody(context, state, isAr),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, ContractsTreeState state, bool isAr) {
    final c = context.arsif;

    if (state.isLoading && state.items.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 110),
        itemCount: 6,
        itemBuilder: (_, _) => Container(
          height: 76,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: c.panel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
        ),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 120),
        children: [
          Icon(Icons.error_outline_rounded, size: 40, color: c.danger),
          const SizedBox(height: 10),
          Text(
            state.error!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: c.ink, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: () =>
                  ref.read(contractsTreeProvider.notifier).refresh(silent: false),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
        ],
      );
    }

    if (state.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 64, 20, 120),
        children: [
          Icon(Icons.folder_off_outlined, size: 42, color: c.inkMuted),
          const SizedBox(height: 10),
          Text(
            isAr ? 'لا توجد عقود مطابقة' : 'No matching contracts',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.inkMuted, fontWeight: FontWeight.w600),
          ),
        ],
      );
    }

    final extraFooter = (state.isLoadingMore || state.hasMore) ? 1 : 0;

    return ListView.builder(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 112),
      itemCount: state.items.length + extraFooter,
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: state.isLoadingMore
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: c.ink,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          );
        }

        final contract = state.items[index];
        final expanded = _expandedContracts.contains(contract.id);
        return _ContractBranchCard(
          contract: contract,
          expanded: expanded,
          expandedCallOffs: _expandedCallOffs,
          isAr: isAr,
          onToggleContract: () => _toggleContract(contract.id),
          onToggleCallOff: _toggleCallOff,
        );
      },
    );
  }
}

class _ContractBranchCard extends ConsumerWidget {
  final ContractModel contract;
  final bool expanded;
  final Set<int> expandedCallOffs;
  final bool isAr;
  final VoidCallback onToggleContract;
  final ValueChanged<int> onToggleCallOff;

  const _ContractBranchCard({
    required this.contract,
    required this.expanded,
    required this.expandedCallOffs,
    required this.isAr,
    required this.onToggleContract,
    required this.onToggleCallOff,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arsif;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: c.floatingSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: expanded ? c.ink.withValues(alpha: 0.25) : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Level 1: Contract Header
          InkWell(
            onTap: onToggleContract,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: expanded ? 0.25 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      isAr
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      size: 20,
                      color: c.inkMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.panel,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: c.border),
                    ),
                    child: Icon(Icons.description_outlined, size: 19, color: c.ink),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                contract.cnNumber,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _ContractStatusChip(status: contract.status, isAr: isAr),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          contract.title.isNotEmpty
                              ? contract.title
                              : contract.clientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.panel,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: c.border),
                    ),
                    child: Text(
                      '${contract.callOffCount} ${isAr ? 'أمر' : 'OR'}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Level 2: Expanded Call-Offs
          if (expanded)
            _CallOffsListSection(
              contractId: contract.id,
              expandedCallOffs: expandedCallOffs,
              isAr: isAr,
              onToggleCallOff: onToggleCallOff,
            ),
        ],
      ),
    );
  }
}

class _CallOffsListSection extends ConsumerWidget {
  final int contractId;
  final Set<int> expandedCallOffs;
  final bool isAr;
  final ValueChanged<int> onToggleCallOff;

  const _CallOffsListSection({
    required this.contractId,
    required this.expandedCallOffs,
    required this.isAr,
    required this.onToggleCallOff,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arsif;
    final asyncCallOffs = ref.watch(contractCallOffsProvider(contractId));

    return Container(
      decoration: BoxDecoration(
        color: c.panel.withValues(alpha: 0.55),
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: asyncCallOffs.when(
        loading: () => Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: c.ink),
            ),
          ),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            err.toString(),
            style: TextStyle(fontSize: 12, color: c.danger),
          ),
        ),
        data: (callOffs) {
          if (callOffs.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Text(
                isAr ? 'لا توجد أوامر عمل تحت هذا العقد' : 'No call-offs under this contract',
                style: TextStyle(fontSize: 12, color: c.inkMuted),
              ),
            );
          }

          return Column(
            children: callOffs.map((co) {
              final coExpanded = expandedCallOffs.contains(co.id);
              return _CallOffBranchTile(
                callOff: co,
                expanded: coExpanded,
                isAr: isAr,
                onToggle: () => onToggleCallOff(co.id),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _CallOffBranchTile extends StatelessWidget {
  final CallOffModel callOff;
  final bool expanded;
  final bool isAr;
  final VoidCallback onToggle;

  const _CallOffBranchTile({
    required this.callOff,
    required this.expanded,
    required this.isAr,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.border.withValues(alpha: 0.7))),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 11, 14, 11),
              child: Column(
                children: [
                  Row(
                    children: [
                      AnimatedRotation(
                        turns: expanded ? 0.25 : 0.0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          isAr
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          size: 18,
                          color: c.inkMuted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.assignment_outlined,
                        size: 17,
                        color: const Color(0xFF0052D9),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    callOff.orNumber,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (callOff.isExhausted)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.dangerSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      isAr ? 'مستنفذ' : 'Exhausted',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: c.danger,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (callOff.title.isNotEmpty)
                              Text(
                                callOff.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.inkMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              formatUsd(callOff.remainingAmount),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: callOff.isExhausted ? c.danger : c.ink,
                              ),
                            ),
                          ),
                          Text(
                            '${callOff.invoiceCount} ${isAr ? 'فاتورة' : 'inv'}',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: c.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Subtle Call-Off utilization progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: callOff.utilizationRatio,
                      minHeight: 4,
                      backgroundColor: c.border,
                      color: callOff.isExhausted ? c.danger : c.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Level 3: Invoices under this Call-Off
          if (expanded)
            _CallOffInvoicesSection(
              callOffId: callOff.id,
              isAr: isAr,
            ),
        ],
      ),
    );
  }
}

class _CallOffInvoicesSection extends ConsumerWidget {
  final int callOffId;
  final bool isAr;

  const _CallOffInvoicesSection({
    required this.callOffId,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arsif;
    final state = ref.watch(callOffInvoicesProvider(callOffId));

    return Container(
      color: c.canvas,
      child: state.isLoading && state.items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2, color: c.ink),
                ),
              ),
            )
          : state.items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: Text(
                    isAr
                        ? 'لا توجد فواتير تحت أمر العمل هذا'
                        : 'No invoices under this call-off',
                    style: TextStyle(fontSize: 12, color: c.inkMuted),
                  ),
                )
              : Column(
                  children: [
                    ...state.items.map(
                      (inv) => InkWell(
                        onTap: () => InvoiceDetailSheet.show(context, inv),
                        child: Container(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            32,
                            10,
                            14,
                            10,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: c.border.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 17,
                                color: c.success,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Text(
                                            '#${inv.invoiceNumber}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: c.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _InvoiceMiniStatus(
                                          status: inv.status,
                                          isAr: isAr,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      formatShortDate(inv.invoiceDate),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: c.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  formatUsd(inv.totalAmount),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                isAr
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 17,
                                color: c.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (state.hasMore)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: TextButton(
                          onPressed: state.isLoadingMore
                              ? null
                              : () => ref
                                  .read(callOffInvoicesProvider(callOffId)
                                      .notifier)
                                  .loadMore(),
                          child: state.isLoadingMore
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: c.ink,
                                  ),
                                )
                              : Text(
                                  isAr
                                      ? 'عرض المزيد (${state.items.length}/${state.total})'
                                      : 'Load more (${state.items.length}/${state.total})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _ContractStatusChip extends StatelessWidget {
  final String status;
  final bool isAr;

  const _ContractStatusChip({required this.status, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    Color bg = c.tile;
    Color fg = c.inkMuted;
    String label;

    switch (status) {
      case 'active':
        bg = c.successSoft;
        fg = c.success;
        label = isAr ? 'ساري' : 'Active';
        break;
      case 'new':
        bg = const Color(0xFFE0ECFA);
        fg = const Color(0xFF0052D9);
        label = isAr ? 'جديد' : 'New';
        break;
      case 'draft':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = isAr ? 'مسودة' : 'Draft';
        break;
      default:
        label = isAr ? 'مغلق' : 'Closed';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _InvoiceMiniStatus extends StatelessWidget {
  final String status;
  final bool isAr;

  const _InvoiceMiniStatus({required this.status, required this.isAr});

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    Color bg = c.tile;
    Color fg = c.inkMuted;
    String label;

    switch (status) {
      case 'paid':
        bg = c.successSoft;
        fg = c.success;
        label = isAr ? 'مدفوعة' : 'Paid';
        break;
      case 'stamped':
        bg = const Color(0xFFE0ECFA);
        fg = const Color(0xFF0052D9);
        label = isAr ? 'مختومة' : 'Stamped';
        break;
      case 'pending_stamp':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = isAr ? 'بانتظار الختم' : 'Pending';
        break;
      default:
        label = isAr ? 'مسودة' : 'Draft';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
