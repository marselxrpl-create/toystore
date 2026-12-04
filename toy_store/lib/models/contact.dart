class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.purchasesCount,
  });

  final int id;
  final String name;
  final String? phone;
  final String? address;
  final int? purchasesCount;

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        purchasesCount: (json['purchases_count'] as num?)?.toInt(),
      );
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
  });

  final int id;
  final String name;
  final String? phone;
  final String? address;

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
        phone: json['phone'] as String?,
        address: json['address'] as String?,
      );
}
