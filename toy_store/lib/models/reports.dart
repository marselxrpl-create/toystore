import 'analytics.dart';

class ReportPeriod {
  const ReportPeriod({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  factory ReportPeriod.fromJson(Map<String, dynamic>? json) => ReportPeriod(
        from: DateTime.tryParse(json?['from'] as String? ?? '') ?? DateTime.now(),
        to: DateTime.tryParse(json?['to'] as String? ?? '') ?? DateTime.now(),
      );
}

class ProfitLossReport {
  const ProfitLossReport({
    required this.period,
    required this.grossSales,
    required this.discount,
    required this.returns,
    required this.netSales,
    required this.transactions,
    required this.hpp,
    required this.grossProfit,
    required this.operationalCost,
    required this.netProfit,
    required this.totalPurchases,
    required this.daily,
    required this.bestSellers,
    required this.lowStock,
  });

  final ReportPeriod period;
  final double grossSales;
  final double discount;
  final double returns;
  final double netSales;
  final int transactions;
  final double hpp;
  final double grossProfit;
  final double operationalCost;
  final double netProfit;
  final double totalPurchases;
  final List<ChartPoint> daily;
  final List<TopProduct> bestSellers;
  final List<LowStockItem> lowStock;

  double get grossProfitFromSalesAndPurchases => netSales - totalPurchases;

  factory ProfitLossReport.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'];
    final best = json['best_sellers'];
    final low = json['low_stock'];

    return ProfitLossReport(
      period: ReportPeriod.fromJson((json['period'] as Map?)?.cast<String, dynamic>()),
      grossSales: (json['gross_sales'] as num?)?.toDouble() ?? 0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      returns: (json['returns'] as num?)?.toDouble() ?? 0,
      netSales: (json['net_sales'] as num?)?.toDouble() ?? 0,
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      hpp: (json['hpp'] as num?)?.toDouble() ?? 0,
      grossProfit: (json['gross_profit'] as num?)?.toDouble() ?? 0,
      operationalCost: (json['operational_cost'] as num?)?.toDouble() ?? 0,
      netProfit: (json['net_profit'] as num?)?.toDouble() ?? 0,
      totalPurchases: (json['total_purchases'] as num?)?.toDouble() ?? 0,
      daily: daily is List ? daily.map((e) => ChartPoint.fromJson(e as Map<String, dynamic>)).toList() : const [],
      bestSellers: best is List ? best.map((e) => TopProduct.fromJson(e as Map<String, dynamic>)).toList() : const [],
      lowStock: low is List ? low.map((e) => LowStockItem.fromJson(e as Map<String, dynamic>)).toList() : const [],
    );
  }
}

class PaymentMethodTotal {
  const PaymentMethodTotal({required this.method, required this.transactions, required this.total});

  final String method;
  final int transactions;
  final double total;

  factory PaymentMethodTotal.fromJson(Map<String, dynamic> json) => PaymentMethodTotal(
        method: json['payment_method'] as String? ?? 'cash',
        transactions: (json['transactions'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toDouble() ?? 0,
      );

  String get label {
    switch (method) {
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

class SalesReport {
  const SalesReport({
    required this.period,
    required this.transactions,
    required this.grossSales,
    required this.discount,
    required this.netSales,
    required this.averagePerTransaction,
    required this.daily,
    required this.byPaymentMethod,
    required this.topProducts,
  });

  final ReportPeriod period;
  final int transactions;
  final double grossSales;
  final double discount;
  final double netSales;
  final double averagePerTransaction;
  final List<ChartPoint> daily;
  final List<PaymentMethodTotal> byPaymentMethod;
  final List<TopProduct> topProducts;

  factory SalesReport.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'];
    final methods = json['by_payment_method'];
    final top = json['top_products'];

    return SalesReport(
      period: ReportPeriod.fromJson((json['period'] as Map?)?.cast<String, dynamic>()),
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      grossSales: (json['gross_sales'] as num?)?.toDouble() ?? 0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      netSales: (json['net_sales'] as num?)?.toDouble() ?? 0,
      averagePerTransaction: (json['average_per_transaction'] as num?)?.toDouble() ?? 0,
      daily: daily is List ? daily.map((e) => ChartPoint.fromJson(e as Map<String, dynamic>)).toList() : const [],
      byPaymentMethod: methods is List
          ? methods.map((e) => PaymentMethodTotal.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
      topProducts: top is List ? top.map((e) => TopProduct.fromJson(e as Map<String, dynamic>)).toList() : const [],
    );
  }
}

class SupplierTotal {
  const SupplierTotal({required this.supplier, required this.purchases, required this.total});

  final String supplier;
  final int purchases;
  final double total;

  factory SupplierTotal.fromJson(Map<String, dynamic> json) => SupplierTotal(
        supplier: json['supplier'] as String? ?? '-',
        purchases: (json['purchases'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toDouble() ?? 0,
      );
}

class PurchaseReport {
  const PurchaseReport({
    required this.period,
    required this.totalPurchases,
    required this.transactionCount,
    required this.bySupplier,
    required this.stockIn,
    required this.stockOut,
    required this.stockAdjustment,
  });

  final ReportPeriod period;
  final double totalPurchases;
  final int transactionCount;
  final List<SupplierTotal> bySupplier;
  final int stockIn;
  final int stockOut;
  final int stockAdjustment;

  factory PurchaseReport.fromJson(Map<String, dynamic> json) {
    final bySupplier = json['by_supplier'];
    final summary = (json['stock_movement_summary'] as Map?)?.cast<String, dynamic>() ?? const {};

    return PurchaseReport(
      period: ReportPeriod.fromJson((json['period'] as Map?)?.cast<String, dynamic>()),
      totalPurchases: (json['total_purchases'] as num?)?.toDouble() ?? 0,
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      bySupplier: bySupplier is List
          ? bySupplier.map((e) => SupplierTotal.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
      stockIn: (summary['in'] as num?)?.toInt() ?? 0,
      stockOut: (summary['out'] as num?)?.toInt() ?? 0,
      stockAdjustment: (summary['adjustment'] as num?)?.toInt() ?? 0,
    );
  }
}

class StockMovementPoint {
  const StockMovementPoint({
    required this.date,
    required this.type,
    required this.quantity,
    required this.movements,
  });

  final DateTime date;
  final String type;
  final int quantity;
  final int movements;

  factory StockMovementPoint.fromJson(Map<String, dynamic> json) => StockMovementPoint(
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        type: json['type'] as String? ?? 'in',
        quantity: (json['quantity'] as num?)?.toInt() ?? 0,
        movements: (json['movements'] as num?)?.toInt() ?? 0,
      );
}

class StockHistoryReport {
  const StockHistoryReport({
    required this.period,
    required this.transactions,
    required this.totalSales,
    required this.topProducts,
    required this.daily,
    required this.byMovementType,
  });

  final ReportPeriod period;
  final int transactions;
  final double totalSales;
  final List<TopProduct> topProducts;
  final List<ChartPoint> daily;
  final List<MovementTypeTotal> byMovementType;

  factory StockHistoryReport.fromJson(Map<String, dynamic> json) {
    final daily = json['daily'];
    final top = json['top_products'];
    final byType = json['by_movement_type'];

    return StockHistoryReport(
      period: ReportPeriod.fromJson((json['period'] as Map?)?.cast<String, dynamic>()),
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      totalSales: (json['total_sales'] as num?)?.toDouble() ?? 0,
      topProducts: top is List
          ? top.map((e) => TopProduct.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
      daily: daily is List ? daily.map((e) => ChartPoint.fromJson(e as Map<String, dynamic>)).toList() : const [],
      byMovementType: byType is List
          ? byType.map((e) => MovementTypeTotal.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
    );
  }
}

class MovementTypeTotal {
  const MovementTypeTotal({required this.type, required this.label, required this.total, required this.movements});

  final String type;
  final String label;
  final double total;
  final int movements;

  factory MovementTypeTotal.fromJson(Map<String, dynamic> json) => MovementTypeTotal(
        type: json['type'] as String? ?? 'in',
        label: json['label'] as String? ?? 'Masuk',
        total: (json['total'] as num?)?.toDouble() ?? 0,
        movements: (json['movements'] as num?)?.toInt() ?? 0,
      );
}

class StockReport {
  const StockReport({
    required this.period,
    required this.products,
    required this.totalStock,
    required this.inventoryValue,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.lowStock,
    required this.history,
    required this.movementCount,
  });

  final ReportPeriod period;
  final int products;
  final int totalStock;
  final double inventoryValue;
  final int lowStockCount;
  final int outOfStockCount;
  final List<LowStockItem> lowStock;
  final List<StockMovementPoint> history;
  final int movementCount;

  factory StockReport.fromJson(Map<String, dynamic> json) {
    final low = json['low_stock'];
    final history = json['history'];

    return StockReport(
      period: ReportPeriod.fromJson((json['period'] as Map?)?.cast<String, dynamic>()),
      products: (json['products'] as num?)?.toInt() ?? 0,
      totalStock: (json['total_stock'] as num?)?.toInt() ?? 0,
      inventoryValue: (json['inventory_value'] as num?)?.toDouble() ?? 0,
      lowStockCount: (json['low_stock_count'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['out_of_stock_count'] as num?)?.toInt() ?? 0,
      lowStock: low is List ? low.map((e) => LowStockItem.fromJson(e as Map<String, dynamic>)).toList() : const [],
      history: history is List
          ? history.map((e) => StockMovementPoint.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
      movementCount: (json['movement_count'] as num?)?.toInt() ?? 0,
    );
  }
}
