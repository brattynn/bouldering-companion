import 'package:drift/drift.dart';

import 'routes_table.dart';
import 'visits_table.dart';

/// One row per route touched during a visit. Attempts = sends + fails is
/// derived at query/display time and never stored.
class VisitRouteLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get visitId =>
      integer().references(Visits, #id, onDelete: KeyAction.cascade)();
  IntColumn get routeId =>
      integer().references(Routes, #id, onDelete: KeyAction.cascade)();
  IntColumn get sends => integer().withDefault(const Constant(0))();
  IntColumn get fails => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
}
