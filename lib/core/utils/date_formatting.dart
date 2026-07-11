import 'package:intl/intl.dart';

final _dateFormat = DateFormat.yMMMd();
final _monthYearFormat = DateFormat.yMMMM();

String formatDate(DateTime date) => _dateFormat.format(date);

String formatMonthYear(DateTime date) => _monthYearFormat.format(date);
