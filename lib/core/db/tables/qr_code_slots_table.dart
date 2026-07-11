import 'package:drift/drift.dart';

/// Exactly 6 fixed slots, one per family member. Rows are seeded once in
/// [MigrationStrategy.onCreate] and QrSlotsDao intentionally exposes no
/// insert/delete methods — only update — so the "exactly 6" invariant
/// holds at the code-surface level.
class QrCodeSlots extends Table {
  IntColumn get slotIndex => integer()();
  TextColumn get memberName => text().withDefault(const Constant(''))();
  TextColumn get imagePath => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {slotIndex};
}
