import 'package:flutter/foundation.dart';

import '../models/product.dart';

class CartItem {
  CartItem({required this.product, this.quantity = 1});

  final Product product;
  int quantity;

  double get subtotal => product.sellingPrice * quantity;
}

class CartProvider extends ChangeNotifier {
  final Map<int, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList(growable: false);
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

  int get itemCount => _items.length;

  int get totalQuantity => _items.values.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.values.fold(0, (sum, item) => sum + item.subtotal);

  double totalWithDiscount(double discount) {
    final value = subtotal - discount;
    return value < 0 ? 0 : value;
  }

  /// Menambahkan produk ke keranjang dengan validasi stok di sisi klien.
  /// Backend tetap memeriksa ulang stok saat transaksi disimpan.
  String? add(Product product, {int quantity = 1}) {
    if (product.stock <= 0) {
      return 'Stok ${product.name} habis.';
    }

    final existing = _items[product.id];
    final nextQuantity = (existing?.quantity ?? 0) + quantity;

    if (nextQuantity > product.stock) {
      return 'Stok ${product.name} hanya ${product.stock}.';
    }

    _items[product.id] = CartItem(product: product, quantity: nextQuantity);
    notifyListeners();
    return null;
  }

  void increment(int productId) {
    final item = _items[productId];
    if (item == null) return;
    if (item.quantity >= item.product.stock) {
      return;
    }
    item.quantity += 1;
    notifyListeners();
  }

  void decrement(int productId) {
    final item = _items[productId];
    if (item == null) return;

    if (item.quantity <= 1) {
      _items.remove(productId);
    } else {
      item.quantity -= 1;
    }

    notifyListeners();
  }

  void setQuantity(int productId, int quantity) {
    final item = _items[productId];
    if (item == null) return;

    if (quantity <= 0) {
      _items.remove(productId);
    } else {
      item.quantity = quantity > item.product.stock ? item.product.stock : quantity;
    }

    notifyListeners();
  }

  void remove(int productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
