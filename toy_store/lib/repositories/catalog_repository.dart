import '../core/services/api_client.dart';
import '../models/category.dart';
import '../models/contact.dart';
import '../models/paginated.dart';
import '../models/product.dart';

class CatalogRepository {
  CatalogRepository(this._api);

  final ApiClient _api;

  Future<Paginated<Product>> products({
    String? search,
    int? categoryId,
    bool lowStock = false,
    bool onlyAvailable = false,
    int page = 1,
    int perPage = 30,
  }) async {
    final response = await _api.get('/products', query: {
      'search': search,
      'category_id': categoryId,
      'low_stock': lowStock,
      'in_stock': onlyAvailable,
      'page': page,
      'per_page': perPage,
    });

    return Paginated.fromJson(response, Product.fromJson);
  }

  Future<Product> product(int id) async {
    final response = await _api.get('/products/$id');
    return Product.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<List<Category>> categories({String? search}) async {
    final response = await _api.get('/categories', query: {'search': search});
    return Paginated.listFromJson(response, Category.fromJson);
  }

  Future<List<Supplier>> suppliers({String? search}) async {
    final response = await _api.get('/suppliers', query: {'search': search});
    return Paginated.listFromJson(response, Supplier.fromJson);
  }

  Future<List<Customer>> customers({String? search}) async {
    final response = await _api.get('/customers', query: {'search': search});
    return Paginated.listFromJson(response, Customer.fromJson);
  }

  Future<Product> createProduct(Map<String, dynamic> payload, {String? imagePath}) async {
    final response = await _api.postMultipart(
      '/products',
      fields: _stringify(payload),
      filePath: imagePath,
    );

    return Product.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<Product> updateProduct(int id, Map<String, dynamic> payload, {String? imagePath}) async {
    dynamic response;

    if (imagePath != null) {
      response = await _api.postMultipart(
        '/products/$id',
        fields: {..._stringify(payload), '_method': 'PUT'},
        filePath: imagePath,
      );
    } else {
      response = await _api.put('/products/$id', body: payload);
    }

    return Product.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteProduct(int id) async {
    await _api.delete('/products/$id');
  }

  Future<Category> createCategory(Map<String, dynamic> payload) async {
    final response = await _api.post('/categories', body: payload);
    return Category.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<Category> updateCategory(int id, Map<String, dynamic> payload) async {
    final response = await _api.put('/categories/$id', body: payload);
    return Category.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteCategory(int id) async {
    await _api.delete('/categories/$id');
  }

  Future<Supplier> createSupplier(Map<String, dynamic> payload) async {
    final response = await _api.post('/suppliers', body: payload);
    return Supplier.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<Supplier> updateSupplier(int id, Map<String, dynamic> payload) async {
    final response = await _api.put('/suppliers/$id', body: payload);
    return Supplier.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteSupplier(int id) async {
    await _api.delete('/suppliers/$id');
  }

  Map<String, String> _stringify(Map<String, dynamic> payload) {
    final result = <String, String>{};
    payload.forEach((key, value) {
      if (value == null) return;
      result[key] = value is bool ? (value ? '1' : '0') : '$value';
    });
    return result;
  }
}
