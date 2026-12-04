import '../core/utils/formatters.dart';

class SaleItem {
  const SaleItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.unitCost,
    required this.subtotal,
  });

  final int id;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double unitCost;
  final double subtotal;

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        productId: (json['product_id'] as num?)?.toInt() ?? 0,
        productName: json['product_name'] as String? ?? '-',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
        unitCost: (json['unit_cost'] as num?)?.toDouble() ?? 0,
        subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      );
}

class Sale {
  const Sale({
    required this.id,
    required this.invoiceNumber,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paidAmount,
    required this.change,
    required this.paymentMethod,
    required this.status,
    required this.items,
    this.customerName,
    this.cashierName,
    this.soldAt,
    this.notes,
  });

  final int id;
  final String invoiceNumber;
  final double subtotal;
  final double discount;
  final double total;
  final double paidAmount;
  final double change;
  final String paymentMethod;
  final String status;
  final List<SaleItem> items;
  final String? customerName;
  final String? cashierName;
  final DateTime? soldAt;
  final String? notes;

  factory Sale.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final user = json['user'];
    final items = json['items'];

    return Sale(
      id: (json['id'] as num?)?.toInt() ?? 0,
      invoiceNumber: json['invoice_number'] as String? ?? '-',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
      change: (json['change'] as num?)?.toDouble() ?? 0,
      paymentMethod: json['payment_method'] as String? ?? 'cash',
      status: json['status'] as String? ?? 'completed',
      items: items is List ? items.map((e) => SaleItem.fromJson(e as Map<String, dynamic>)).toList() : const [],
      customerName: customer is Map ? customer['name'] as String? : null,
      cashierName: user is Map ? user['name'] as String? : null,
      soldAt: Formatters.parseDate(json['sold_at'] as String?),
      notes: json['notes'] as String?,
    );
  }

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  String get paymentLabel {
    switch (paymentMethod) {
      case 'qris':
        return 'QRIS';
      case 'transfer':
        return 'Transfer';
      case 'debit':
        return 'Kartu Debit';
      default:
        return 'Tunai';
    }
  }
}
