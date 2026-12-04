import '../core/services/api_client.dart';
import '../models/customer.dart';
import '../models/paginated.dart';
import '../models/sale.dart';

class SalesRepository {
  SalesRepository(this._api);

  final ApiClient _api;

  Future<Sale> create({
    required List<({int productId, int quantity})> items,
    required String paymentMethod,
    int? customerId,
    String? customerName,
    double discount = 0,
    double? paidAmount,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'payment_method': paymentMethod,
      'discount': discount,
      'items': items.map((item) => {'product_id': item.productId, 'quantity': item.quantity}).toList(),
    };

    if (customerId != null) body['customer_id'] = customerId;
    if (customerName != null && customerName.isNotEmpty) body['customer_name'] = customerName;
    if (paidAmount != null) body['paid_amount'] = paidAmount;
    if (notes != null && notes.isNotEmpty) body['notes'] = notes;

    final response = await _api.post('/sales', body: body);

    return Sale.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<Paginated<Sale>> history({
    String? search,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool today = false,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _api.get('/sales', query: {
      'search': search,
      'today': today,
      if (dateFrom != null) 'date_from': _date(dateFrom),
      if (dateTo != null) 'date_to': _date(dateTo),
      'page': page,
      'per_page': perPage,
    });

    return Paginated.fromJson(response, Sale.fromJson);
  }

  Future<Sale> detail(int id) async {
    final response = await _api.get('/sales/$id');
    return Sale.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<List<Customer>> customers({String? search}) async {
    final response = await _api.get('/customers', query: {'search': search});
    return Paginated.listFromJson(response, Customer.fromJson);
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
