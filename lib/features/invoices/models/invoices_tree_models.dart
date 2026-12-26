double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

class ContractModel {
  final int id;
  final String cnNumber;
  final String title;
  final String clientName;
  final String location;
  final String startDate;
  final String endDate;
  final double totalAmount;
  final String status; // active | new | draft | closed
  final int itemCount;
  final int callOffCount;

  const ContractModel({
    required this.id,
    required this.cnNumber,
    required this.title,
    required this.clientName,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.totalAmount,
    required this.status,
    required this.itemCount,
    required this.callOffCount,
  });

  factory ContractModel.fromJson(Map<String, dynamic> j) => ContractModel(
        id: _toInt(j['id']),
        cnNumber: (j['cn_number'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        clientName: (j['client_name'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        startDate: (j['start_date'] ?? '').toString(),
        endDate: (j['end_date'] ?? '').toString(),
        totalAmount: _toDouble(j['total_amount']),
        status: (j['status'] ?? 'active').toString(),
        itemCount: _toInt(j['item_count']),
        callOffCount: _toInt(j['call_off_count']),
      );
}

class CallOffModel {
  final int id;
  final int contractId;
  final String orNumber;
  final String title;
  final String location;
  final String startDate;
  final String endDate;
  final bool signedByBoth;
  final double totalAmount;
  final double billedAmount;
  final double receivedAmount;
  final double remainingAmount;
  final String status; // open | closed
  final int invoiceCount;
  final bool isExhausted;
  final bool isExpired;

  const CallOffModel({
    required this.id,
    required this.contractId,
    required this.orNumber,
    required this.title,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.signedByBoth,
    required this.totalAmount,
    required this.billedAmount,
    required this.receivedAmount,
    required this.remainingAmount,
    required this.status,
    required this.invoiceCount,
    required this.isExhausted,
    required this.isExpired,
  });

  double get utilizationRatio {
    if (totalAmount <= 0) return 0;
    return (billedAmount / totalAmount).clamp(0.0, 1.0);
  }

  factory CallOffModel.fromJson(Map<String, dynamic> j) => CallOffModel(
        id: _toInt(j['id']),
        contractId: _toInt(j['contract_id']),
        orNumber: (j['or_number'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        startDate: (j['start_date'] ?? '').toString(),
        endDate: (j['end_date'] ?? '').toString(),
        signedByBoth: j['signed_by_both'] == true,
        totalAmount: _toDouble(j['total_amount']),
        billedAmount: _toDouble(j['billed_amount']),
        receivedAmount: _toDouble(j['received_amount']),
        remainingAmount: _toDouble(j['remaining_amount']),
        status: (j['status'] ?? 'open').toString(),
        invoiceCount: _toInt(j['invoice_count']),
        isExhausted: j['is_exhausted'] == true,
        isExpired: j['is_expired'] == true,
      );
}

class InvoiceItemModel {
  final int id;
  final String itemCode;
  final String description;
  final String unit;
  final double unitPrice;
  final double quantity;
  final double total;

  const InvoiceItemModel({
    required this.id,
    required this.itemCode,
    required this.description,
    required this.unit,
    required this.unitPrice,
    required this.quantity,
    required this.total,
  });

  factory InvoiceItemModel.fromJson(Map<String, dynamic> j) => InvoiceItemModel(
        id: _toInt(j['id']),
        itemCode: (j['item_code'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        unit: (j['unit'] ?? '').toString(),
        unitPrice: _toDouble(j['unit_price']),
        quantity: _toDouble(j['quantity']),
        total: _toDouble(j['total']),
      );
}

class InvoiceModel {
  final int id;
  final int contractId;
  final int callOffId;
  final String invoiceNumber;
  final String invoiceDate;
  final String sentDate;
  final String remittanceDate;
  final String deliveryNote;
  final String clientName;
  final String location;
  final double totalAmount;
  final double? callOffTotal;
  final double? receivedAmount;
  final String status; // draft | pending_stamp | stamped | paid
  final String stampType;
  final String notes;
  final String contractCn;
  final String callOffOr;

  const InvoiceModel({
    required this.id,
    required this.contractId,
    required this.callOffId,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.sentDate,
    required this.remittanceDate,
    required this.deliveryNote,
    required this.clientName,
    required this.location,
    required this.totalAmount,
    this.callOffTotal,
    this.receivedAmount,
    required this.status,
    required this.stampType,
    required this.notes,
    required this.contractCn,
    required this.callOffOr,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> j) => InvoiceModel(
        id: _toInt(j['id']),
        contractId: _toInt(j['contract_id']),
        callOffId: _toInt(j['call_off_id']),
        invoiceNumber: (j['invoice_number'] ?? '').toString(),
        invoiceDate: (j['invoice_date'] ?? '').toString(),
        sentDate: (j['sent_date'] ?? '').toString(),
        remittanceDate: (j['remittance_date'] ?? '').toString(),
        deliveryNote: (j['delivery_note'] ?? '').toString(),
        clientName: (j['client_name'] ?? '').toString(),
        location: (j['location'] ?? '').toString(),
        totalAmount: _toDouble(j['total_amount']),
        callOffTotal: j['call_off_total'] != null ? _toDouble(j['call_off_total']) : null,
        receivedAmount: j['received_amount'] != null ? _toDouble(j['received_amount']) : null,
        status: (j['status'] ?? 'draft').toString(),
        stampType: (j['stamp_type'] ?? '').toString(),
        notes: (j['notes'] ?? '').toString(),
        contractCn: (j['contract_cn'] ?? '').toString(),
        callOffOr: (j['call_off_or'] ?? '').toString(),
      );
}

class InvoiceDetailModel {
  final InvoiceModel invoice;
  final List<InvoiceItemModel> items;
  final ContractModel? contract;
  final CallOffModel? callOff;

  const InvoiceDetailModel({
    required this.invoice,
    required this.items,
    this.contract,
    this.callOff,
  });

  factory InvoiceDetailModel.fromJson(Map<String, dynamic> j) => InvoiceDetailModel(
        invoice: InvoiceModel.fromJson((j['invoice'] as Map<String, dynamic>?) ?? const {}),
        items: ((j['items'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(InvoiceItemModel.fromJson)
            .toList(),
        contract: j['contract'] is Map<String, dynamic>
            ? ContractModel.fromJson(j['contract'] as Map<String, dynamic>)
            : null,
        callOff: j['call_off'] is Map<String, dynamic>
            ? CallOffModel.fromJson(j['call_off'] as Map<String, dynamic>)
            : null,
      );
}
