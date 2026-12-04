import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../models/stock_movement.dart';
import '../repositories/stock_repository.dart';

class StockProvider extends ChangeNotifier {
  StockProvider(this._repository);

  final StockRepository _repository;

  final List<StockMovement> _movements = [];
  bool _loading = false;
  bool _saving = false;
  String? _error;
  String _typeFilter = '';
  int? _productFilter;
  String? _reasonFilter;
  int _page = 1;
  int _lastPage = 1;

  List<StockMovement> get movements => List.unmodifiable(_movements);
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  String get typeFilter => _typeFilter;
  bool get hasMore => _page < _lastPage;

  Future<void> load({String type = '', String? reason, int? productId, bool reset = true}) async {
    if (reset) {
      _typeFilter = type;
      _reasonFilter = (reason == null || reason.isEmpty) ? null : reason;
      _productFilter = productId;
      _page = 1;
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final result = await _repository.movements(
        productId: _productFilter,
        type: _typeFilter.isEmpty ? null : _typeFilter,
        reason: _reasonFilter,
        page: _page,
        perPage: 30,
      );

      if (reset) _movements.clear();
      _movements.addAll(result.data);
      _page = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_loading || !hasMore) return;
    _page += 1;
    await load(reset: false);
  }

  Future<StockMovement> record({
    required int productId,
    required String type,
    required int quantity,
    String? reason,
  }) async {
    _saving = true;
    notifyListeners();

    try {
      final movement = await _repository.record(
        productId: productId,
        type: type,
        quantity: quantity,
        reason: reason,
      );
      await load(type: _typeFilter, reason: _reasonFilter, productId: _productFilter);
      return movement;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
