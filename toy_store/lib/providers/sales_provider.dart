import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../models/customer.dart';
import '../models/sale.dart';
import '../repositories/sales_repository.dart';

class SalesProvider extends ChangeNotifier {
  SalesProvider(this._repository);

  final SalesRepository _repository;

  final List<Sale> _history = [];
  final List<Customer> _customers = [];
  bool _loading = false;
  bool _saving = false;
  bool _onlyToday = false;
  String? _error;
  int _page = 1;
  int _lastPage = 1;

  List<Sale> get history => List.unmodifiable(_history);
  List<Customer> get customers => List.unmodifiable(_customers);
  bool get loading => _loading;
  bool get saving => _saving;
  bool get onlyToday => _onlyToday;
  String? get error => _error;
  bool get hasMore => _page < _lastPage;

  Future<void> loadHistory({bool today = false, bool reset = true}) async {
    if (reset) {
      _onlyToday = today;
      _page = 1;
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final result = await _repository.history(
        today: _onlyToday,
        page: _page,
        perPage: 20,
      );

      if (reset) _history.clear();
      _history.addAll(result.data);
      _page = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadCustomers() async {
    try {
      final data = await _repository.customers();
      _customers.clear();
      _customers.addAll(data);
      notifyListeners();
    } on ApiException catch (error) {
      _error = error.detail;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_loading || !hasMore) return;
    _page += 1;
    await loadHistory(reset: false);
  }

  Future<Sale> checkout({
    required List<({int productId, int quantity})> items,
    required String paymentMethod,
    int? customerId,
    String? customerName,
    double discount = 0,
    double? paidAmount,
    String? notes,
  }) async {
    _saving = true;
    _error = null;
    notifyListeners();

    try {
      final sale = await _repository.create(
        items: items,
        paymentMethod: paymentMethod,
        customerId: customerId,
        customerName: customerName,
        discount: discount,
        paidAmount: paidAmount,
        notes: notes,
      );

      _history.insert(0, sale);
      return sale;
    } on ApiException catch (error) {
      _error = error.detail;
      rethrow;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<Sale> detail(int id) => _repository.detail(id);
}
