import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/arsif_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/web_file_opener.dart';
import '../../../shared/widgets/in_app_pdf_viewer.dart';
import '../models/invoices_tree_models.dart';
import '../providers/invoices_tree_providers.dart';

/// Spacious mobile Invoice Detail & Preview Sheet (Level 4 of the Tree).
class InvoiceDetailSheet {
  static Future<void> show(BuildContext context, InvoiceModel invoice) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InvoiceDetailSheetBody(initialInvoice: invoice),
    );
  }
}

class _InvoiceDetailSheetBody extends ConsumerStatefulWidget {
  final InvoiceModel initialInvoice;

  const _InvoiceDetailSheetBody({required this.initialInvoice});

  @override
  ConsumerState<_InvoiceDetailSheetBody> createState() =>
      _InvoiceDetailSheetBodyState();
}

class _InvoiceDetailSheetBodyState
    extends ConsumerState<_InvoiceDetailSheetBody> {
  bool _busyPdf = false;
  bool _busyDocx = false;
  bool _busyAction = false;
  String? _actionMessage;
  bool _actionIsError = false;

  @override
  void initState() {
    super.initState();
    // Silently warm the PDF into memory cache (from backend Redis in ~5ms)
    // so tapping "عرض PDF" opens the in-app viewer instantaneously!
    Future.microtask(() {
      if (!mounted) return;
      if (ref.read(authProvider).hasPermission('invoices.export')) {
        ref.read(invoicePdfBytesProvider(widget.initialInvoice.id));
      }
    });
  }

  void _setFeedback(String msg, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _actionMessage = msg;
      _actionIsError = isError;
    });
  }

  Future<void> _openPdf(InvoiceModel inv) async {
    setState(() {
      _busyPdf = true;
      _actionMessage = null;
    });
    try {
      final bytes = await ref.read(invoicePdfBytesProvider(inv.id).future);
      if (!mounted) return;
      final settings = ref.read(appSettingsProvider);
      await InAppPdfViewer.show(
        context: context,
        title: settings.isAr
            ? 'فاتورة #${inv.invoiceNumber}'
            : 'Invoice #${inv.invoiceNumber}',
        fileName: 'Invoice_${inv.invoiceNumber}.pdf',
        bytes: bytes,
        isAr: settings.isAr,
        isDark: settings.isDark,
      );
    } catch (e) {
      _setFeedback(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyPdf = false);
    }
  }

  Future<void> _downloadDocx(InvoiceModel inv) async {
    setState(() {
      _busyDocx = true;
      _actionMessage = null;
    });
    try {
      final bytes = await ref
          .read(apiClientProvider)
          .getBytes('/invoices/${inv.id}/export-docx');
      WebFileOpener.openOrDownload(
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        fileName: 'Invoice_${inv.invoiceNumber}.docx',
        openInTab: false,
      );
    } catch (e) {
      _setFeedback(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyDocx = false);
    }
  }

  Future<void> _markPaid(InvoiceModel inv, bool isAr) async {
    setState(() {
      _busyAction = true;
      _actionMessage = null;
    });
    try {
      await ref.read(apiClientProvider).postJson('/invoices/${inv.id}/pay');
      ref.invalidate(invoiceDetailProvider(inv.id));
      ref.invalidate(callOffInvoicesProvider(inv.callOffId));
      ref.invalidate(contractCallOffsProvider(inv.contractId));
      _setFeedback(isAr ? 'تم تأكيد استلام الفاتورة' : 'Invoice marked as paid');
    } catch (e) {
      _setFeedback(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _digitalStamp(InvoiceModel inv, bool isAr) async {
    setState(() {
      _busyAction = true;
      _actionMessage = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .postJson('/invoices/${inv.id}/digital-stamp');
      ref.invalidate(invoiceDetailProvider(inv.id));
      ref.invalidate(callOffInvoicesProvider(inv.callOffId));
      _setFeedback(isAr ? 'تم الختم الرقمي بنجاح' : 'Digitally stamped');
    } catch (e) {
      _setFeedback(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    final settings = ref.watch(appSettingsProvider);
    final auth = ref.watch(authProvider);
    final isAr = settings.isAr;
    final detailAsync = ref.watch(invoiceDetailProvider(widget.initialInvoice.id));

    final detail = detailAsync.asData?.value;
    final inv = detail?.invoice ?? widget.initialInvoice;
    final callOff = detail?.callOff;
    final contract = detail?.contract;
    final items = detail?.items ?? const <InvoiceItemModel>[];

    final canExport = auth.hasPermission('invoices.export');
    final canUpdate = auth.hasPermission('invoices.update');
    final canStamp = auth.hasPermission('invoices.stamp');

    final maxHeight = MediaQuery.of(context).size.height * 0.90;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: settings.textDirection,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: c.canvas,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border.all(color: c.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle & Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
              child: Column(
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
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.panel,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.border),
                        ),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: 20,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _StatusBadge(status: inv.status, isAr: isAr),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${contract?.cnNumber ?? inv.contractCn} • ${callOff?.orNumber ?? inv.callOffOr}',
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
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: c.inkMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: c.border),

            // Scrollable Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Financial Summary Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.panel,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isAr ? 'مبلغ هذه الفاتورة' : 'This Payment',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.inkMuted,
                                ),
                              ),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  formatUsd(inv.totalAmount),
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (callOff != null) ...[
                            const SizedBox(height: 12),
                            Divider(height: 1, color: c.border),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricTile(
                                    label: isAr ? 'مبلغ الكول أوف' : 'Call-Off',
                                    value: formatUsd(callOff.totalAmount),
                                  ),
                                ),
                                Expanded(
                                  child: _MetricTile(
                                    label: isAr ? 'المستلم' : 'Received',
                                    value: formatUsd(callOff.receivedAmount),
                                    valueColor: c.success,
                                  ),
                                ),
                                Expanded(
                                  child: _MetricTile(
                                    label: isAr ? 'المتبقي' : 'Remaining',
                                    value: formatUsd(callOff.remainingAmount),
                                    valueColor: callOff.isExhausted
                                        ? c.danger
                                        : c.ink,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Metadata Grid
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.floatingSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.border),
                      ),
                      child: Column(
                        children: [
                          _InfoRow(
                            label: isAr ? 'العميل' : 'Client',
                            value: inv.clientName.isNotEmpty
                                ? inv.clientName
                                : (contract?.clientName ?? '—'),
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            label: isAr ? 'تاريخ الفاتورة' : 'Invoice Date',
                            value: formatShortDate(inv.invoiceDate),
                            ltr: true,
                          ),
                          if (inv.sentDate.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              label: isAr ? 'تاريخ الإرسال' : 'Sent Date',
                              value: formatShortDate(inv.sentDate),
                              ltr: true,
                            ),
                          ],
                          if (inv.remittanceDate.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              label: isAr ? 'تاريخ الاستلام' : 'Remittance',
                              value: formatShortDate(inv.remittanceDate),
                              ltr: true,
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Line Items Section
                    Text(
                      isAr ? 'فقرات الفاتورة (${items.length})' : 'Clauses (${items.length})',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (detailAsync.isLoading && items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: c.ink,
                            ),
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: c.panel,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.border),
                        ),
                        child: Text(
                          isAr ? 'لا توجد فقرات مسجلة' : 'No clauses',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: c.inkMuted),
                        ),
                      )
                    else
                      ...items.map(
                        (item) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.floatingSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (item.itemCode.isNotEmpty)
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          item.itemCode,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: c.inkMuted,
                                          ),
                                        ),
                                      ),
                                    Text(
                                      item.description,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: c.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        '${item.quantity} ${item.unit} × ${formatUsd(item.unitPrice)}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: c.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  formatUsd(item.total),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (_actionMessage != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _actionIsError ? c.dangerSoft : c.successSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _actionMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _actionIsError ? c.danger : c.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Sticky Bottom RBAC Action Bar
            if (canExport || canUpdate || canStamp)
              Container(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottomInset),
                decoration: BoxDecoration(
                  color: c.floatingSurface,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canExport)
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _busyPdf ? null : () => _openPdf(inv),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                              ),
                              icon: _busyPdf
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: c.accentFg,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.picture_as_pdf_rounded,
                                      size: 18,
                                    ),
                              label: Text(isAr ? 'عرض PDF' : 'View PDF'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  _busyDocx ? null : () => _downloadDocx(inv),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: c.ink,
                                side: BorderSide(color: c.border),
                                minimumSize: const Size.fromHeight(44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: _busyDocx
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: c.ink,
                                      ),
                                    )
                                  : const Icon(Icons.download_rounded, size: 18),
                              label: Text(isAr ? 'تحميل Word' : 'DOCX'),
                            ),
                          ),
                        ],
                      ),
                    if ((canUpdate && inv.status != 'paid') ||
                        (canStamp &&
                            (inv.status == 'draft' ||
                                inv.status == 'pending_stamp'))) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (canStamp &&
                              (inv.status == 'draft' ||
                                  inv.status == 'pending_stamp'))
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _busyAction
                                    ? null
                                    : () => _digitalStamp(inv, isAr),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: c.ink,
                                  side: BorderSide(color: c.border),
                                  minimumSize: const Size.fromHeight(42),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.verified_outlined, size: 17),
                                label: Text(isAr ? 'ختم رقمي' : 'Stamp'),
                              ),
                            ),
                          if (canStamp &&
                              (inv.status == 'draft' ||
                                  inv.status == 'pending_stamp') &&
                              canUpdate &&
                              inv.status != 'paid')
                            const SizedBox(width: 8),
                          if (canUpdate && inv.status != 'paid')
                            Expanded(
                              child: TextButton.icon(
                                onPressed: _busyAction
                                    ? null
                                    : () => _markPaid(inv, isAr),
                                style: TextButton.styleFrom(
                                  foregroundColor: c.success,
                                  backgroundColor: c.successSoft,
                                  minimumSize: const Size.fromHeight(42),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.check_circle_outline_rounded,
                                    size: 17),
                                label: Text(
                                  isAr ? 'تأكيد الاستلام' : 'Mark Paid',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetricTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: c.inkMuted),
        ),
        const SizedBox(height: 2),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? c.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool ltr;

  const _InfoRow({
    required this.label,
    required this.value,
    this.ltr = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.arsif;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12.5, color: c.inkMuted),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Directionality(
            textDirection: ltr ? TextDirection.ltr : Directionality.of(context),
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final bool isAr;

  const _StatusBadge({required this.status, required this.isAr});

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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
