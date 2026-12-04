import 'package:flutter/foundation.dart' hide Category;

import '../core/services/api_client.dart';
import '../models/category.dart';
import '../models/contact.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';

class CatalogProvider extends ChangeNotifier {
  CatalogProvider(this._repository);

  final CatalogRepository _repository;

  final List<Product> _products = [];
  final List<Category> _categories = [];
  final List<Supplier> _suppliers = [];

  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  int _lastPage = 1;
  String _search = '';
  int? _categoryId;
  bool _lowStockOnly = false;

  List<Product> get products => List.unmodifiable(_products);
  List<Category> get categories => List.unmodifiable(_categories);
  List<Supplier> get suppliers => List.unmodifiable(_suppliers);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  String? get error => _error;
  bool get hasMore => _page < _lastPage;
  String get search => _search;
  int? get categoryId => _categoryId;
  bool get lowStockOnly => _lowStockOnly;

  Future<void> loadProducts({
    String? search,
    int? categoryId,
    bool? lowStock,
    bool reset = true,
  }) async {
    if (reset) {
      _search = search ?? _search;
      _categoryId = categoryId;
      if (lowStock != null) _lowStockOnly = lowStock;
      _page = 1;
      _loading = true;
    } else {
      if (!hasMore) return;
      _loadingMore = true;
    }

    _error = null;
    notifyListeners();

    try {
      final result = await _repository.products(
        search: _search.isEmpty ? null : _search,
        categoryId: _categoryId,
        lowStock: _lowStockOnly,
        page: _page,
        perPage: 30,
      );

      if (reset) _products.clear();
      _products.addAll(result.data);
      _page = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreProducts() async {
    if (_loading || _loadingMore || !hasMore) return;
    _page += 1;
    await loadProducts(reset: false);
  }

  Future<void> loadCategories() async {
    try {
      final data = await _repository.categories();
      _categories
        ..clear()
        ..addAll(data);
      notifyListeners();
    } on ApiException catch (error) {
      _error = error.detail;
      notifyListeners();
    }
  }

  Future<void> loadSuppliers() async {
    try {
      final data = await _repository.suppliers();
      _suppliers
        ..clear()
        ..addAll(data);
      notifyListeners();
    } on ApiException catch (error) {
      _error = error.detail;
      notifyListeners();
    }
  }

  Future<Product> createProduct(Map<String, dynamic> payload, {String? imagePath}) async {
    final product = await _repository.createProduct(payload, imagePath: imagePath);
    await loadProducts(reset: true);
    return product;
  }

  Future<Product> updateProduct(int id, Map<String, dynamic> payload, {String? imagePath}) async {
    final product = await _repository.updateProduct(id, payload, imagePath: imagePath);
    await loadProducts(reset: true);
    return product;
  }

  Future<void> deleteProduct(int id) async {
    await _repository.deleteProduct(id);
    _products.removeWhere((product) => product.id == id);
    notifyListeners();
  }

  Future<void> createCategory(String name, String? description) async {
    await _repository.createCategory({'name': name, 'description': description});
    await loadCategories();
  }

  Future<void> updateCategory(int id, String name, String? description) async {
    await _repository.updateCategory(id, {'name': name, 'description': description});
    await loadCategories();
  }

  Future<void> deleteCategory(int id) async {
    await _repository.deleteCategory(id);
    await loadCategories();
  }

  Future<void> createSupplier(String name, String? phone, String? address) async {
    await _repository.createSupplier({'name': name, 'phone': phone, 'address': address});
    await loadSuppliers();
  }

  Future<void> updateSupplier(int id, String name, String? phone, String? address) async {
    await _repository.updateSupplier(id, {'name': name, 'phone': phone, 'address': address});
    await loadSuppliers();
  }

  Future<void> deleteSupplier(int id) async {
    await _repository.deleteSupplier(id);
    await loadSuppliers();
  }

  Future<Product> fetchProduct(int id) => _repository.product(id);

  Product? productById(int id) {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }
}
