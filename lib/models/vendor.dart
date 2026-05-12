class Vendor {
  final String id;
  final String name;
  final String? contactPerson;
  final String mobile;
  final double totalBalance;
  final bool isOffline;

  double get pendingBalance => totalBalance;

  Vendor({
    required this.id,
    required this.name,
    this.contactPerson,
    required this.mobile,
    this.totalBalance = 0.0,
    this.isOffline = false,
  });

  factory Vendor.fromJson(Map<String, dynamic> json) {
    return Vendor(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      contactPerson: json['contactPerson'],
      mobile: json['mobile'] ?? '',
      totalBalance: (json['totalBalance'] ?? 0).toDouble(),
      isOffline: json['isOffline'] ?? false,
    );
  }
}
