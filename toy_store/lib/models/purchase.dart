import '../core/utils/formatters.dart';

class PurchaseItem {
  const PurchaseItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCost,
    required this.subtotal,
  });

  final int id;
  final int productId;
  final String productName;
  final int quantity;
  final double unitCost;
  final double subtotal;

  factory PurchaseItem.fromJson(Map<String, dynamic> json) => PurchaseItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        productId: (json['product_id'] as num?)?.toInt() ?? 0,
        productName: json['product_name'] as String? ?? '-',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        unitCost: (json['unit_cost'] as num?)?.toDouble() ?? 0,
        subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      );
}

class Purchase {
  const Purchase({
    required this.id,
    required this.invoiceNumber,
    required this.total,
    required this.status,
    required this.items,
    this.supplierName,
    this.supplierPhone,
    this.createdByName,
    this.purchasedAt,
    this.createdAt,
    this.notes,
  });

  final int id;
  final String invoiceNumber;
  final double total;
  final String status;
  final List<PurchaseItem> items;
  final String? supplierName;
  final String? supplierPhone;
  final String? createdByName;
  final DateTime? purchasedAt;
  final DateTime? createdAt;
  final String? notes;

  factory Purchase.fromJson(Map<String, dynamic> json) {
    final supplier = json['supplier'];
    final user = json['user'];
    final items = json['items'];

    return Purchase(
      id: (json['id'] as num?)?.toInt() ?? 0,
      invoiceNumber: json['invoice_number'] as String? ?? '-',
      total: (json['total'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'draft',
      items: items is List ? items.map((e) => PurchaseItem.fromJson(e as Map<String, dynamic>)).toList() : const [],
      supplierName: supplier is Map ? supplier['name'] as String? : null,
      supplierPhone: supplier is Map ? supplier['phone'] as String? : null,
      createdByName: user is Map ? user['name'] as String? : null,
      purchasedAt: Formatters.parseDate(json['purchased_at'] as String?),
      createdAt: Formatters.parseDate(json['created_at'] as String?),
      notes: json['notes'] as String?,
    );
  }

  bool get isDraft => status == 'draft';
  bool get isCompleted => status == 'completed';

  String get statusLabel {
    switch (status) {
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return 'Draft';
    }
  }

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);
}
