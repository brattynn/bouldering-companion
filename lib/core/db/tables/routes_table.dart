import 'package:drift/drift.dart';

/// A boulder/climbing route at the gym.
///
/// vGrade is stored as an int (not the "V5" string) so sorting/filtering
/// is numerically correct once grades reach V10+. -1 represents "VB".
class Routes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  IntColumn get vGrade => integer()();
  TextColumn get imagePath => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
