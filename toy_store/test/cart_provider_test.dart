import 'package:flutter_test/flutter_test.dart';
import 'package:toy_store/models/product.dart';
import 'package:toy_store/providers/cart_provider.dart';

Product _product({int id = 1, int stock = 5, double price = 50000}) => Product(
      id: id,
      categoryId: 1,
      name: 'Mobil RC',
      sku: 'TOY-001',
      purchasePrice: 30000,
      sellingPrice: price,
      stock: stock,
      minStock: 2,
      isActive: true,
    );

void main() {
  group('CartProvider', () {
    test('menambahkan produk menghitung subtotal dan jumlah', () {
      final cart = CartProvider();

      final error = cart.add(_product(), quantity: 2);

      expect(error, isNull);
      expect(cart.itemCount, 1);
      expect(cart.totalQuantity, 2);
      expect(cart.subtotal, 100000);
    });

    test('menolak jumlah melebihi stok', () {
      final cart = CartProvider();

      final error = cart.add(_product(stock: 2), quantity: 3);

      expect(error, contains('hanya 2'));
      expect(cart.isEmpty, isTrue);
    });

    test('menolak produk yang stoknya habis', () {
      final cart = CartProvider();

      final error = cart.add(_product(stock: 0));

      expect(error, contains('habis'));
      expect(cart.isEmpty, isTrue);
    });

    test('increment dibatasi stok dan decrement menghapus item di angka 1', () {
      final cart = CartProvider();
      cart.add(_product(stock: 2));

      cart.increment(1);
      cart.increment(1);
      expect(cart.items.first.quantity, 2);

      cart.decrement(1);
      expect(cart.items.first.quantity, 1);

      cart.decrement(1);
      expect(cart.isEmpty, isTrue);
    });

    test('total after discount tidak pernah negatif', () {
      final cart = CartProvider();
      cart.add(_product(price: 10000));

      expect(cart.totalWithDiscount(5000), 5000);
      expect(cart.totalWithDiscount(20000), 0);
    });
  });
}
