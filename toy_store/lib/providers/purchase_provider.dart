import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../models/purchase.dart';
import '../repositories/purchase_repository.dart';

class PurchaseProvider extends ChangeNotifier {
  PurchaseProvider(this._repository);

  final PurchaseRepository _repository;

  final List<Purchase> _purchases = [];
  bool _loading = false;
  bool _saving = false;
  String? _error;
  String _statusFilter = '';

  List<Purchase> get purchases => List.unmodifiable(_purchases);
  bool get loading => _loading;
  bool get saving => _saving;
  String? get error => _error;
  String get statusFilter => _statusFilter;

  Future<void> load({String status = ''}) async {
    _loading = true;
    _statusFilter = status;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.list(status: status.isEmpty ? null : status);
      _purchases
        ..clear()
        ..addAll(result.data);
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Purchase> create({
    required int supplierId,
    required List<({int productId, int quantity, double unitCost})> items,
    String? notes,
  }) async {
    _saving = true;
    notifyListeners();

    try {
      final purchase = await _repository.create(supplierId: supplierId, items: items, notes: notes);
      await load(status: _statusFilter);
      return purchase;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<Purchase> confirm(int id) async {
    _saving = true;
    notifyListeners();

    try {
      final purchase = await _repository.confirm(id);
      final index = _purchases.indexWhere((element) => element.id == id);
      if (index >= 0) {
        _purchases[index] = purchase;
      }
      return purchase;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<Purchase> detail(int id) => _repository.detail(id);
}
