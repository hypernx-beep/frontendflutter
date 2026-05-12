class Customer {
  final String id;
  final String name;
  final String mobile;
  final String? billingAddress;
  final double pendingBalance;
  final bool isOffline;

  Customer({
    required this.id,
    required this.name,
    required this.mobile,
    this.billingAddress,
    this.pendingBalance = 0.0,
    this.isOffline = false,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      mobile: json['mobile'] ?? '',
      billingAddress: json['address'] ?? json['billingAddress'],
      pendingBalance: (json['pendingBalance'] ?? 0.0).toDouble(),
      isOffline: json['isOffline'] ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Customer && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
