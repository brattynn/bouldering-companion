import 'package:drift/drift.dart';

/// A gym-related purchase. amountCents is stored as an int (not a float)
/// to avoid rounding drift when summing for the all-time total.
class Purchases extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get amountCents => integer()();
  TextColumn get description => text()();
  DateTimeColumn get date => dateTime()();
}
