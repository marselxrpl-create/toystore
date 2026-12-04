import '../core/utils/formatters.dart';

class Expense {
  const Expense({
    required this.id,
    required this.description,
    required this.amount,
    this.expenseDate,
    this.userName,
  });

  final int id;
  final String description;
  final double amount;
  final DateTime? expenseDate;
  final String? userName;

  factory Expense.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return Expense(
      id: (json['id'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '-',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      expenseDate: Formatters.parseDate(json['expense_date'] as String?),
      userName: user is Map ? user['name'] as String? : null,
    );
  }
}
