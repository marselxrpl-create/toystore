import '../core/services/api_client.dart';
import '../models/paginated.dart';
import '../models/purchase.dart';

class PurchaseRepository {
  PurchaseRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Purchase>> list({String? status, String? search, int page = 1}) async {
    final response = await _api.get('/purchases', query: {
      'status': status,
      'search': search,
      'page': page,
      'per_page': 20,
    });

    return Paginated.fromJson(response, Purchase.fromJson);
  }

  Future<Purchase> detail(int id) async {
    final response = await _api.get('/purchases/$id');
    return Purchase.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<Purchase> create({
    required int supplierId,
    required List<({int productId, int quantity, double unitCost})> items,
    String? notes,
  }) async {
    final response = await _api.post('/purchases', body: {
      'supplier_id': supplierId,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      'items': items
          .map((item) => {
                'product_id': item.productId,
                'quantity': item.quantity,
                'unit_cost': item.unitCost,
              })
          .toList(),
    });

    return Purchase.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<Purchase> confirm(int id) async {
    final response = await _api.post('/purchases/$id/confirm');
    return Purchase.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }
}
