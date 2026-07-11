import 'package:drift/drift.dart';

/// A single gym session. Counts (all-time/yearly/monthly) are computed by
/// aggregating this table, not stored as separate counters.
class Visits extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get notes => text().nullable()();
}
