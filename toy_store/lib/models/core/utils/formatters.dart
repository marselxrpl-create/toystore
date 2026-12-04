import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _number = NumberFormat.decimalPattern('id_ID');

  static final DateFormat _date = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy • HH:mm', 'id_ID');
  static final DateFormat _shortDate = DateFormat('d MMM', 'id_ID');
  static final DateFormat _apiDate = DateFormat('yyyy-MM-dd');

  static String rupiah(num? value) => _currency.format(value ?? 0);

  static String number(num? value) => _number.format(value ?? 0);

  static String date(DateTime? value) => value == null ? '-' : _date.format(value);

  static String dateTime(DateTime? value) => value == null ? '-' : _dateTime.format(value);

  static String shortDate(DateTime value) => _shortDate.format(value);

  static String apiDate(DateTime value) => _apiDate.format(value);

  static DateTime? parseDate(String? value) =>
      value == null || value.isEmpty ? null : DateTime.tryParse(value)?.toLocal();

  static String stockLabel(int stock) => '$stock pcs';
}
