import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../models/reports.dart';
import '../repositories/report_repository.dart';

class ReportProvider extends ChangeNotifier {
  ReportProvider(this._repository);

  final ReportRepository _repository;

  ReportRange _range = ReportRange.month;
  DateTime? _customFrom;
  DateTime? _customTo;

  ProfitLossReport? _profitLoss;
  SalesReport? _sales;
  PurchaseReport? _purchases;
  StockReport? _stock;
  StockHistoryReport? _stockHistory;

  bool _loading = false;
  String? _error;

  ReportRange get range => _range;
  DateTime? get customFrom => _customFrom;
  DateTime? get customTo => _customTo;
  ProfitLossReport? get profitLoss => _profitLoss;
  SalesReport? get sales => _sales;
  PurchaseReport? get purchases => _purchases;
  StockReport? get stock => _stock;
  StockHistoryReport? get stockHistory => _stockHistory;

  bool get hasProfitLoss => _profitLoss != null;
  bool get hasSales => _sales != null;
  bool get hasPurchases => _purchases != null;
  bool get hasStock => _stock != null;
  bool get hasStockHistory => _stockHistory != null;

  bool get loading => _loading;
  String? get error => _error;

  bool get usingCustomRange => _range == ReportRange.custom && _customFrom != null && _customTo != null;

  Future<void> setRange(ReportRange range, {DateTime? from, DateTime? to}) async {
    _range = range;
    _customFrom = from;
    _customTo = to;
    notifyListeners();
  }

  void setMonthYear(int year, int month) {
    _customFrom = DateTime(year, month, 1);
    _customTo = DateTime(year, month + 1, 0, 23, 59, 59);
    _range = ReportRange.custom;
    notifyListeners();
  }

  Future<void> loadProfitLoss() async {
    await _guard(() async {
      _profitLoss = await _repository.profitLoss(_range, from: _customFrom, to: _customTo);
    });
  }

  Future<void> loadProfitLossMonth(int year, int month) async {
    setMonthYear(year, month);
    await loadProfitLoss();
  }

  Future<void> loadSales() async {
    await _guard(() async {
      _sales = await _repository.sales(_range, from: _customFrom, to: _customTo);
    });
  }

  Future<void> loadPurchases() async {
    await _guard(() async {
      _purchases = await _repository.purchases(_range, from: _customFrom, to: _customTo);
    });
  }

  Future<void> loadStock() async {
    await _guard(() async {
      _stock = await _repository.stock(_range, from: _customFrom, to: _customTo);
    });
  }

  Future<void> loadStockHistory() async {
    await _guard(() async {
      _stockHistory = await _repository.stockHistory(_range, from: _customFrom, to: _customTo);
    });
  }

  Future<void> loadStockHistoryMonth(int year, int month) async {
    setMonthYear(year, month);
    await loadStockHistory();
  }

  Future<void> loadSalesMonth(int year, int month) async {
    setMonthYear(year, month);
    await loadSales();
  }

  Future<void> loadPurchasesMonth(int year, int month) async {
    setMonthYear(year, month);
    await loadPurchases();
  }

  Future<void> _guard(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}