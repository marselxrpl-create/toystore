import '../core/services/api_client.dart';
import '../models/expense.dart';
import '../models/paginated.dart';
import '../models/user.dart';

class ExpenseList {
  const ExpenseList({required this.items, required this.total});

  final List<Expense> items;
  final double total;
}

class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  Future<List<User>> users({String? search, String? role}) async {
    final response = await _api.get('/users', query: {'search': search, 'role': role});
    return Paginated.listFromJson(response, User.fromJson);
  }

  Future<User> create(Map<String, dynamic> payload) async {
    final response = await _api.post('/users', body: payload);
    return User.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<User> update(int id, Map<String, dynamic> payload) async {
    final response = await _api.put('/users/$id', body: payload);
    return User.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<void> delete(int id) async {
    await _api.delete('/users/$id');
  }

  Future<ExpenseList> expenses({DateTime? from, DateTime? to}) async {
    final response = await _api.get('/expenses', query: {
      if (from != null) 'date_from': _date(from),
      if (to != null) 'date_to': _date(to),
    });

    final map = (response as Map).cast<String, dynamic>();

    return ExpenseList(
      items: Paginated.listFromJson(map, Expense.fromJson),
      total: (map['total'] as num?)?.toDouble() ?? 0,
    );
  }

  Future<Expense> createExpense(Map<String, dynamic> payload) async {
    final response = await _api.post('/expenses', body: payload);
    return Expense.fromJson(((response as Map)['data'] as Map).cast<String, dynamic>());
  }

  Future<void> deleteExpense(int id) async {
    await _api.delete('/expenses/$id');
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
