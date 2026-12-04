class ChartPoint {
  const ChartPoint({
    required this.date,
    required this.total,
    required this.transactions,
  });

  final DateTime date;
  final double total;
  final int transactions;

  factory ChartPoint.fromJson(Map<String, dynamic> json) => ChartPoint(
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        total: (json['total'] as num?)?.toDouble() ?? 0,
        transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      );
}

class TopProduct {
  const TopProduct({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.revenue,
  });

  final int productId;
  final String productName;
  final int quantity;
  final double revenue;

  factory TopProduct.fromJson(Map<String, dynamic> json) => TopProduct(
        productId: (json['product_id'] as num?)?.toInt() ?? 0,
        productName: json['product_name'] as String? ?? '-',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      );
}

class LowStockItem {
  const LowStockItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.stock,
    required this.minStock,
  });

  final int id;
  final String name;
  final String sku;
  final int stock;
  final int minStock;

  factory LowStockItem.fromJson(Map<String, dynamic> json) => LowStockItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
        sku: json['sku'] as String? ?? '-',
        stock: (json['stock'] as num?)?.toInt() ?? 0,
        minStock: (json['min_stock'] as num?)?.toInt() ?? 0,
      );
}
