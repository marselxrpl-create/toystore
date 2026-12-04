import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:toy_store/core/utils/formatters.dart';
import 'package:toy_store/models/product.dart';
import 'package:toy_store/models/reports.dart';
import 'package:toy_store/models/sale.dart';
import 'package:toy_store/models/user.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('Formatter', () {
    test('format rupiah memakai simbol dan pemisah ribuan', () {
      expect(Formatters.rupiah(150000), 'Rp 150.000');
      expect(Formatters.rupiah(0), 'Rp 0');
    });

    test('format tanggal bahasa Indonesia', () {
      expect(Formatters.date(DateTime(2026, 10, 5)), '5 Okt 2026');
    });
  });

  group('Model', () {
    test('Product membaca status stok dan harga', () {
      final product = Product.fromJson({
        'id': 1,
        'category_id': 2,
        'category': {'id': 2, 'name': 'Boneka'},
        'name': 'Boneka Beruang',
        'sku': 'TOY-004',
        'purchase_price': 95000,
        'selling_price': 150000,
        'stock': 4,
        'min_stock': 6,
        'image_url': null,
        'stock_status': 'low',
        'is_active': true,
      });

      expect(product.categoryName, 'Boneka');
      expect(product.sellingPrice, 150000);
      expect(product.isLowStock, isTrue);
      expect(product.isOutOfStock, isFalse);
    });

    test('Sale membaca item dan menghitung total quantity', () {
      final sale = Sale.fromJson({
        'id': 7,
        'invoice_number': 'INV-20261028-0001',
        'subtotal': 200000,
        'discount': 5000,
        'total': 195000,
        'paid_amount': 200000,
        'change': 5000,
        'payment_method': 'qris',
        'status': 'completed',
        'sold_at': '2026-10-28T10:00:00+00:00',
        'items': [
          {'id': 1, 'product_id': 3, 'product_name': 'Puzzle', 'quantity': 2, 'unit_price': 100000, 'unit_cost': 60000, 'subtotal': 200000},
        ],
      });

      expect(sale.totalQuantity, 2);
      expect(sale.paymentLabel, 'QRIS');
      expect(sale.items.first.productName, 'Puzzle');
    });

    test('ProfitLossReport memetakan angka dari API', () {
      final report = ProfitLossReport.fromJson({
        'period': {'from': '2026-10-01', 'to': '2026-10-31'},
        'gross_sales': 1200000,
        'discount': 20000,
        'returns': 0,
        'net_sales': 1180000,
        'transactions': 12,
        'hpp': 800000,
        'gross_profit': 380000,
        'operational_cost': 150000,
        'net_profit': 230000,
        'total_purchases': 2500000,
        'daily': [
          {'date': '2026-10-01', 'transactions': 2, 'total': 200000},
        ],
        'best_sellers': [],
        'low_stock': [],
      });

      expect(report.netProfit, 230000);
      expect(report.grossProfit - (report.netSales - report.hpp), 0);
      expect(report.daily.single.total, 200000);
    });

    test('UserRole dipetakan dari API', () {
      expect(UserRole.fromApi('owner'), UserRole.owner);
      expect(UserRole.fromApi('admin'), UserRole.admin);
      expect(UserRole.fromApi('kasir'), UserRole.kasir);
      expect(UserRole.fromApi(null), UserRole.kasir);
    });
  });
}
