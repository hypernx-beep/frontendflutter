class StockEntry {
  final String id;
  final String invoiceNo;
  final String supplierName;
  final DateTime date;
  final double totalAmount;
  final String status;
  final String paymentStatus;
  final List<StockEntryItem> items;
  final bool isOffline;

  StockEntry({
    required this.id,
    required this.invoiceNo,
    required this.supplierName,
    required this.date,
    required this.totalAmount,
    required this.status,
    required this.paymentStatus,
    required this.items,
    this.isOffline = false,
  });

  factory StockEntry.fromJson(Map<String, dynamic> json) {
    return StockEntry(
      id: json['_id'] ?? json['id'] ?? '',
      invoiceNo: json['invoiceNo'] ?? '',
      supplierName: json['supplierName'] ?? '',
      date: DateTime.parse(json['date'] ?? json['createdAt']),
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      status: json['status'] ?? 'Pending',
      paymentStatus: json['paymentStatus'] ?? 'Unpaid',
      items: (json['items'] as List? ?? [])
          .map((item) => StockEntryItem.fromJson(item))
          .toList(),
      isOffline: json['isOffline'] ?? false,
    );
  }
}

class StockEntryItem {
  final String productName;
  final double quantity;
  final double purchasePrice;

  StockEntryItem({
    required this.productName,
    required this.quantity,
    required this.purchasePrice,
  });

  factory StockEntryItem.fromJson(Map<String, dynamic> json) {
    return StockEntryItem(
      productName: json['productName'] ?? '',
      quantity: (json['quantity'] ?? 0).toDouble(),
      purchasePrice: (json['purchasePrice'] ?? 0).toDouble(),
    );
  }
}
