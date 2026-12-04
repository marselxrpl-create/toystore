import '../core/utils/formatters.dart';

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    this.productName,
    this.productSku,
    this.userName,
    this.reason,
    this.referenceType,
    this.createdAt,
  });

  final int id;
  final int productId;
  final String type;
  final int quantity;
  final String? productName;
  final String? productSku;
  final String? userName;
  final String? reason;
  final String? referenceType;
  final DateTime? createdAt;

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    final product = json['product'];
    final user = json['user'];

    return StockMovement(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['product_id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'in',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      productName: product is Map ? product['name'] as String? : null,
      productSku: product is Map ? product['sku'] as String? : null,
      userName: user is Map ? user['name'] as String? : null,
      reason: json['reason'] as String?,
      referenceType: json['reference_type'] as String?,
      createdAt: Formatters.parseDate(json['created_at'] as String?),
    );
  }

  bool get isIncoming => quantity > 0;

  String get typeLabel {
    switch (type) {
      case 'in':
        return 'Stok Masuk';
      case 'out':
        return 'Stok Keluar';
      default:
        return 'Penyesuaian';
    }
  }
}
