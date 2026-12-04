class Category {
  const Category({
    required this.id,
    required this.name,
    this.description,
    this.productsCount,
  });

  final int id;
  final String name;
  final String? description;
  final int? productsCount;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'] as int,
        name: json['name'] as String? ?? '-',
        description: json['description'] as String?,
        productsCount: (json['products_count'] as num?)?.toInt(),
      );
}
