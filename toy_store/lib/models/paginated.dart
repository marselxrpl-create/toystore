class Paginated<T> {
  const Paginated({
    required this.data,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  final List<T> data;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  bool get hasMore => currentPage < lastPage;

  factory Paginated.fromJson(dynamic json, T Function(Map<String, dynamic>) parser) {
    if (json is! Map) {
      return Paginated<T>(data: const [], currentPage: 1, lastPage: 1, total: 0, perPage: 0);
    }

    final raw = json['data'];
    final meta = (json['meta'] as Map?)?.cast<String, dynamic>();

    final items = raw is List
        ? raw.map((e) => parser((e as Map).cast<String, dynamic>())).toList()
        : <T>[];

    return Paginated<T>(
      data: items,
      currentPage: (meta?['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (meta?['last_page'] as num?)?.toInt() ?? 1,
      total: (meta?['total'] as num?)?.toInt() ?? items.length,
      perPage: (meta?['per_page'] as num?)?.toInt() ?? items.length,
    );
  }

  static List<T> listFromJson<T>(dynamic json, T Function(Map<String, dynamic>) parser) {
    final raw = json is Map ? json['data'] : json;
    if (raw is! List) return <T>[];
    return raw.map((e) => parser((e as Map).cast<String, dynamic>())).toList();
  }
}
