import 'package:flutter/foundation.dart';

import '../core/services/api_client.dart';
import '../models/expense.dart';
import '../models/user.dart';
import '../repositories/user_repository.dart';

class UserProvider extends ChangeNotifier {
  UserProvider(this._repository);

  final UserRepository _repository;

  final List<User> _users = [];
  final List<Expense> _expenses = [];

  bool _loading = false;
  String? _error;
  double _expenseTotal = 0;

  List<User> get users => List.unmodifiable(_users);
  List<Expense> get expenses => List.unmodifiable(_expenses);
  bool get loading => _loading;
  String? get error => _error;
  double get expenseTotal => _expenseTotal;

  Future<void> loadUsers() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _repository.users();
      _users
        ..clear()
        ..addAll(data);
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> createUser({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    bool isActive = true,
  }) async {
    await _repository.create({
      'name': name,
      'email': email,
      'password': password,
      'role': role.apiValue,
      'is_active': isActive,
    });
    await loadUsers();
  }

  Future<void> updateUser(
    int id, {
    required String name,
    required String email,
    String? password,
    required UserRole role,
    bool isActive = true,
  }) async {
    await _repository.update(id, {
      'name': name,
      'email': email,
      'role': role.apiValue,
      'is_active': isActive,
      if (password != null && password.isNotEmpty) 'password': password,
    });
    await loadUsers();
  }

  Future<void> deleteUser(int id) async {
    await _repository.delete(id);
    await loadUsers();
  }

  Future<void> loadExpenses() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.expenses();
      _expenses
        ..clear()
        ..addAll(result.items);
      _expenseTotal = result.total;
    } on ApiException catch (error) {
      _error = error.detail;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> createExpense({required String description, required double amount, required DateTime date}) async {
    await _repository.createExpense({
      'description': description,
      'amount': amount,
      'expense_date':
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    });
    await loadExpenses();
  }

  Future<void> deleteExpense(int id) async {
    await _repository.deleteExpense(id);
    await loadExpenses();
  }
}
