import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../models/dashboard_data.dart';
import '../repositories/dashboard_repository.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repository);

  final DashboardRepository _repository;

  DashboardData? _data;
  bool _loading = false;
  String? _error;

  DashboardData? get data => _data;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _data = await _repository.load();
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
