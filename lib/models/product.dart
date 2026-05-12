class Product {
  final String id;
  final String name;
  final String sku;
  final String category;
  final String unit;
  final double? unitValue;
  final double purchasePrice;
  final double sellingPrice;
  final double quantity;
  final String? supplierName;
  final String? manufacturingDate;
  final String? expiryDate;
  final String status;
  final bool isOffline;

  Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.unit,
    this.unitValue,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.quantity,
    this.supplierName,
    this.manufacturingDate,
    this.expiryDate,
    required this.status,
    this.isOffline = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      sku: json['sku'] ?? '',
      category: json['category'] ?? 'All',
      unit: json['unit'] ?? '',
      unitValue: (json['unitValue'] ?? 1).toDouble(),
      purchasePrice: (json['purchasePrice'] ?? 0).toDouble(),
      sellingPrice: (json['sellingPrice'] ?? 0).toDouble(),
      quantity: (json['quantity'] ?? 0).toDouble(),
      supplierName: json['supplierName'],
      manufacturingDate: json['manufacturingDate'],
      expiryDate: json['expiryDate'],
      status: json['status'] ?? 'Normal',
      isOffline: json['isOffline'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'sku': sku,
      'category': category,
      'unit': unit,
      'unitValue': unitValue,
      'purchasePrice': purchasePrice,
      'sellingPrice': sellingPrice,
      'quantity': quantity,
      'supplierName': supplierName,
      'manufacturingDate': manufacturingDate,
      'expiryDate': expiryDate,
      'status': status,
      'isOffline': isOffline,
    };
  }
}
