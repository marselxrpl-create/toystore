class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.sku,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.stock,
    required this.minStock,
    required this.isActive,
    this.categoryName,
    this.imageUrl,
    this.stockStatus = 'safe',
  });

  final int id;
  final int categoryId;
  final String? categoryName;
  final String name;
  final String sku;
  final double purchasePrice;
  final double sellingPrice;
  final int stock;
  final int minStock;
  final bool isActive;
  final String? imageUrl;
  final String stockStatus;

  factory Product.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    return Product(
      id: json['id'] as int,
      categoryId: (json['category_id'] as num).toInt(),
      categoryName: category is Map ? category['name'] as String? : null,
      name: json['name'] as String? ?? '-',
      sku: json['sku'] as String? ?? '-',
      purchasePrice: (json['purchase_price'] as num?)?.toDouble() ?? 0,
      sellingPrice: (json['selling_price'] as num?)?.toDouble() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      minStock: (json['min_stock'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      imageUrl: json['image_url'] as String?,
      stockStatus: json['stock_status'] as String? ?? 'safe',
    );
  }

  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= minStock;
  bool get isSafeStock => stock > minStock;
  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// Warna kategori dipakai untuk ilustrasi kartu produk saat gambar kosong.
  int get paletteIndex => categoryId % 5;
}
