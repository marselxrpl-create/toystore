import '../core/services/api_client.dart';
import '../models/paginated.dart';
import '../models/stock_movement.dart';

class StockRepository {
  StockRepository(this._api);

  final ApiClient _api;

  Future<Paginated<StockMovement>> movements({
    int? productId,
    String? type,
    String? reason,
    int page = 1,
    int perPage = 30,
  }) async {
    final response = await _api.get('/stock-movements', query: {
      'product_id': productId,
      'type': type,
      'reason': reason,
      'page': page,
      'per_page': perPage,
    });

    return Paginated.fromJson(response, StockMovement.fromJson);
  }

  Future<StockMovement> record({
    required int productId,
    required String type,
    required int quantity,
    String? reason,
  }) async {
    final response = await _api.post('/stock-movements', body: {
      'product_id': productId,
      'type': type,
      'quantity': quantity,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });

    return StockMovement.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }
}
