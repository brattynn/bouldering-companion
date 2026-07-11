import 'package:intl/intl.dart';

final _currencyFormat = NumberFormat.simpleCurrency();

String formatCurrency(int cents) => _currencyFormat.format(cents / 100);
