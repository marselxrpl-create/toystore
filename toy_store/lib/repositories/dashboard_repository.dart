import '../core/services/api_client.dart';
import '../models/dashboard_data.dart';

class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<DashboardData> load() async {
    final response = await _api.get('/dashboard');
    return DashboardData.fromJson((response as Map).cast<String, dynamic>());
  }
}
