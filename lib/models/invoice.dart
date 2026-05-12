class Invoice {
  final String id;
  final String invoiceNo;
  final String customerName;
  final double grandTotal;
  final double paidAmount;
  final double pendingAmount;
  final double subtotal;
  final double taxPercent;
  final double taxAmount;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String? customerMobile;
  final List<dynamic>? items;
  final bool isOffline;
  final List<dynamic> paymentHistory;

  Invoice({
    required this.id,
    required this.invoiceNo,
    required this.customerName,
    required this.grandTotal,
    required this.paidAmount,
    required this.pendingAmount,
    required this.subtotal,
    required this.taxPercent,
    required this.taxAmount,
    required this.createdAt,
    this.dueDate,
    this.customerMobile,
    this.items,
    this.isOffline = false,
    this.paymentHistory = const [],
  });

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['_id'] ?? json['id'] ?? '',
      invoiceNo: json['invoiceNo'] ?? '',
      customerName: json['customerName'] ?? 'Walk-in',
      grandTotal: (json['grandTotal'] ?? json['totalAmount'] ?? 0).toDouble(),
      paidAmount: (json['paidAmount'] ?? 0).toDouble(),
      pendingAmount: (json['pendingAmount'] ?? 0).toDouble(),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      taxPercent: (json['taxPercent'] ?? json['tax'] ?? 0).toDouble(),
      taxAmount: (json['taxAmount'] ?? 0).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()).toLocal(),
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate']).toLocal() : null,
      customerMobile: json['customerMobile'],
      items: json['items'],
      isOffline: json['isOffline'] ?? false,
      paymentHistory: (json['paymentHistory'] as List?) ?? [],
    );
  }
}
