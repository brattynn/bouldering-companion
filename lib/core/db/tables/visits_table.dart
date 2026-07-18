import 'package:drift/drift.dart';

/// A single gym session. Counts (all-time/yearly/monthly) are computed by
/// aggregating this table, not stored as separate counters.
class Visits extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  TextColumn get notes => text().nullable()();

  /// True while a visit is an in-progress live session started from the
  /// Log Visit screen; false once finalized (and for all historical visits
  /// created via the bulk "log a past visit" flow).
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  /// Session length in minutes. For a live-started visit this is computed
  /// from [date] (used as the start timestamp) when the visit is finalized;
  /// for a manually-logged past visit it's whatever the user entered. Always
  /// editable afterward, and always nullable — duration is optional for
  /// past visits that don't set one.
  IntColumn get durationMinutes => integer().nullable()();
}
