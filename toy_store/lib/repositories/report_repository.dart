import '../core/services/api_client.dart';
import '../models/reports.dart';

enum ReportRange {
  today('today', 'Hari ini'),
  week('week', 'Minggu ini'),
  month('month', 'Bulan ini'),
  year('year', 'Tahun ini'),
  custom('custom', 'Rentang tanggal');

  const ReportRange(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class ReportRepository {
  ReportRepository(this._api);

  final ApiClient _api;

  Future<ProfitLossReport> profitLoss(ReportRange range, {DateTime? from, DateTime? to}) async {
    final response = await _api.get('/reports/profit-loss', query: _query(range, from, to));
    return ProfitLossReport.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<SalesReport> sales(ReportRange range, {DateTime? from, DateTime? to}) async {
    final response = await _api.get('/reports/sales', query: _query(range, from, to));
    return SalesReport.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<PurchaseReport> purchases(ReportRange range, {DateTime? from, DateTime? to}) async {
    final response = await _api.get('/reports/purchases', query: _query(range, from, to));
    return PurchaseReport.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<StockReport> stock(ReportRange range, {DateTime? from, DateTime? to}) async {
    final response = await _api.get('/reports/stock', query: _query(range, from, to));
    return StockReport.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<StockHistoryReport> stockHistory(ReportRange range, {DateTime? from, DateTime? to}) async {
    final response = await _api.get('/reports/stock-history', query: _query(range, from, to));
    return StockHistoryReport.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Map<String, dynamic> _query(ReportRange range, DateTime? from, DateTime? to) => {
        'period': range.apiValue,
        if (range == ReportRange.custom && from != null) 'date_from': _date(from),
        if (range == ReportRange.custom && to != null) 'date_to': _date(to),
      };

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
