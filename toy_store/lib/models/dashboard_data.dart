import 'analytics.dart';
import 'user.dart';

class DashboardStats {
  const DashboardStats({
    required this.products,
    required this.categories,
    required this.transactionsToday,
    required this.revenueToday,
    required this.revenueMonth,
    required this.lowStock,
    required this.outOfStock,
    required this.safeStock,
  });

  final int products;
  final int categories;
  final int transactionsToday;
  final double revenueToday;
  final double revenueMonth;
  final int lowStock;
  final int outOfStock;
  final int safeStock;

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        products: (json['products'] as num?)?.toInt() ?? 0,
        categories: (json['categories'] as num?)?.toInt() ?? 0,
        transactionsToday: (json['transactions_today'] as num?)?.toInt() ?? 0,
        revenueToday: (json['revenue_today'] as num?)?.toDouble() ?? 0,
        revenueMonth: (json['revenue_month'] as num?)?.toDouble() ?? 0,
        lowStock: (json['low_stock'] as num?)?.toInt() ?? 0,
        outOfStock: (json['out_of_stock'] as num?)?.toInt() ?? 0,
        safeStock: (json['safe_stock'] as num?)?.toInt() ?? 0,
      );
}

class RecentPurchase {
  const RecentPurchase({
    required this.id,
    required this.invoiceNumber,
    required this.total,
    this.supplierName,
    this.purchasedAt,
  });

  final int id;
  final String invoiceNumber;
  final double total;
  final String? supplierName;
  final DateTime? purchasedAt;

  factory RecentPurchase.fromJson(Map<String, dynamic> json) => RecentPurchase(
        id: (json['id'] as num?)?.toInt() ?? 0,
        invoiceNumber: json['invoice_number'] as String? ?? '-',
        total: (json['total'] as num?)?.toDouble() ?? 0,
        supplierName: json['supplier_name'] as String?,
        purchasedAt: DateTime.tryParse(json['purchased_at'] as String? ?? ''),
      );
}

class DashboardData {
  const DashboardData({
    required this.role,
    required this.userName,
    required this.stats,
    required this.chart,
    required this.bestSellers,
    required this.lowStockProducts,
    this.recentPurchases = const [],
    this.netProfitMonth,
    this.grossProfitMonth,
    this.purchasesMonth,
  });

  final UserRole role;
  final String userName;
  final DashboardStats stats;
  final List<ChartPoint> chart;
  final List<TopProduct> bestSellers;
  final List<LowStockItem> lowStockProducts;
  final List<RecentPurchase> recentPurchases;
  final double? netProfitMonth;
  final double? grossProfitMonth;
  final double? purchasesMonth;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final profit = json['profit'] as Map<String, dynamic>?;
    final chart = json['chart'];
    final bestSellers = json['best_sellers'];
    final lowStock = json['low_stock_products'];
    final recentPurchases = json['recent_purchases'];

    return DashboardData(
      role: UserRole.fromApi(json['role'] as String?),
      userName: user?['name'] as String? ?? 'Pengguna',
      stats: DashboardStats.fromJson((json['stats'] as Map?)?.cast<String, dynamic>() ?? const {}),
      chart: chart is List ? chart.map((e) => ChartPoint.fromJson(e as Map<String, dynamic>)).toList() : const [],
      bestSellers:
          bestSellers is List ? bestSellers.map((e) => TopProduct.fromJson(e as Map<String, dynamic>)).toList() : const [],
      lowStockProducts:
          lowStock is List ? lowStock.map((e) => LowStockItem.fromJson(e as Map<String, dynamic>)).toList() : const [],
      recentPurchases: recentPurchases is List
          ? recentPurchases.map((e) => RecentPurchase.fromJson(e as Map<String, dynamic>)).toList()
          : const [],
      netProfitMonth: (profit?['net_profit'] as num?)?.toDouble(),
      grossProfitMonth: (profit?['gross_profit'] as num?)?.toDouble(),
      purchasesMonth: (profit?['total_purchases'] as num?)?.toDouble(),
    );
  }
}
