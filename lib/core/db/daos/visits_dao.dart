import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/routes_table.dart';
import '../tables/visit_route_logs_table.dart';
import '../tables/visits_table.dart';

part 'visits_dao.g.dart';

/// A visit-route log entry joined with the route it refers to, for display
/// on the Visit detail screen.
class VisitLogEntry {
  const VisitLogEntry({required this.log, required this.route});

  final VisitRouteLog log;
  final Route route;
}

@DriftAccessor(tables: [Visits, VisitRouteLogs, Routes])
class VisitsDao extends DatabaseAccessor<AppDatabase> with _$VisitsDaoMixin {
  VisitsDao(super.db);

  Stream<List<Visit>> watchAllVisits() {
    return (select(
      visits,
    )..orderBy([(v) => OrderingTerm(expression: v.date, mode: OrderingMode.desc)]))
        .watch();
  }

  Stream<Visit?> watchVisit(int id) {
    return (select(
      visits,
    )..where((v) => v.id.equals(id))).watchSingleOrNull();
  }

  /// Sum of all finalized/manually-logged visits' saved durations. A
  /// currently-ticking active visit has no [Visit.durationMinutes] yet
  /// (that's only written on finalize), so it's naturally excluded.
  Stream<int> watchTotalClimbTimeMinutes() {
    final totalExp = visits.durationMinutes.sum();
    final query = selectOnly(visits)..addColumns([totalExp]);
    return query.watchSingle().map((row) => row.read(totalExp) ?? 0);
  }

  Stream<int> watchVisitCountAllTime() {
    final countExp = visits.id.count();
    final query = selectOnly(visits)..addColumns([countExp]);
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Stream<int> watchVisitCountForYear(int year) {
    final start = DateTime(year);
    final end = DateTime(year + 1);
    final countExp = visits.id.count();
    final query = selectOnly(visits)
      ..addColumns([countExp])
      ..where(visits.date.isBiggerOrEqualValue(start) & visits.date.isSmallerThanValue(end));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Stream<int> watchVisitCountForMonth(int year, int month) {
    final start = DateTime(year, month);
    final end = DateTime(year, month + 1);
    final countExp = visits.id.count();
    final query = selectOnly(visits)
      ..addColumns([countExp])
      ..where(visits.date.isBiggerOrEqualValue(start) & visits.date.isSmallerThanValue(end));
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  /// Creates a visit plus one log entry per selected route, in a single
  /// transaction, as used by the Log Visit flow.
  Future<int> logVisit({
    required DateTime date,
    String? notes,
    int? durationMinutes,
    required List<VisitRouteLogsCompanion> routeLogs,
  }) {
    return transaction(() async {
      final visitId = await into(visits).insert(
        VisitsCompanion.insert(
          date: date,
          notes: Value(notes),
          durationMinutes: Value(durationMinutes),
        ),
      );
      for (final logEntry in routeLogs) {
        await into(
          visitRouteLogs,
        ).insert(logEntry.copyWith(visitId: Value(visitId)));
      }
      return visitId;
    });
  }

  Future<bool> updateVisitDate(int id, DateTime date) {
    return (update(visits)..where((v) => v.id.equals(id)))
        .write(VisitsCompanion(date: Value(date)))
        .then((rows) => rows > 0);
  }

  Future<int> deleteVisit(int id) =>
      (delete(visits)..where((v) => v.id.equals(id))).go();

  /// Starts a live visit (date = now) that routes can be added to as they're
  /// climbed. Only one active visit is expected to exist at a time; callers
  /// should check [watchActiveVisit] first and navigate into it instead of
  /// calling this again.
  Future<int> startVisit() {
    return into(visits).insert(
      VisitsCompanion.insert(date: DateTime.now(), isActive: const Value(true)),
    );
  }

  /// Marks a visit as finished and saves its elapsed session length. The
  /// visit, its duration, and its logged routes all remain fully editable
  /// afterward — this only affects the "in progress" UI state.
  Future<bool> finalizeVisit(int id, {required int durationMinutes}) {
    return (update(visits)..where((v) => v.id.equals(id)))
        .write(
          VisitsCompanion(
            isActive: const Value(false),
            durationMinutes: Value(durationMinutes),
          ),
        )
        .then((rows) => rows > 0);
  }

  /// Sets or clears a visit's saved duration — used both to fix up a live
  /// timer someone forgot to stop and to add a duration to a visit that was
  /// logged manually (never went through [startVisit]/[finalizeVisit]).
  Future<bool> updateVisitDuration(int id, int? durationMinutes) {
    return (update(visits)..where((v) => v.id.equals(id)))
        .write(VisitsCompanion(durationMinutes: Value(durationMinutes)))
        .then((rows) => rows > 0);
  }

  Stream<Visit?> watchActiveVisit() {
    return (select(visits)..where((v) => v.isActive.equals(true)))
        .watchSingleOrNull();
  }

  Stream<List<VisitLogEntry>> watchVisitLogs(int visitId) {
    final query = select(visitRouteLogs).join([
      innerJoin(routes, routes.id.equalsExp(visitRouteLogs.routeId)),
    ])
      ..where(visitRouteLogs.visitId.equals(visitId))
      ..orderBy([OrderingTerm(expression: routes.name)]);
    return query.watch().map((rows) {
      return rows
          .map(
            (row) => VisitLogEntry(
              log: row.readTable(visitRouteLogs),
              route: row.readTable(routes),
            ),
          )
          .toList();
    });
  }

  /// One-shot read (not a stream) for call sites that just need a snapshot,
  /// such as figuring out which routes are already logged before showing
  /// an "add route" picker.
  Future<List<VisitLogEntry>> getVisitLogs(int visitId) {
    final query = select(visitRouteLogs).join([
      innerJoin(routes, routes.id.equalsExp(visitRouteLogs.routeId)),
    ])..where(visitRouteLogs.visitId.equals(visitId));
    return query.get().then((rows) {
      return rows
          .map(
            (row) => VisitLogEntry(
              log: row.readTable(visitRouteLogs),
              route: row.readTable(routes),
            ),
          )
          .toList();
    });
  }

  Future<int> addLogEntry(VisitRouteLogsCompanion entry) =>
      into(visitRouteLogs).insert(entry);

  Future<bool> updateLogEntry(VisitRouteLogsCompanion entry) {
    final id = entry.id.value;
    return (update(
      visitRouteLogs,
    )..where((l) => l.id.equals(id))).write(entry).then((rows) => rows > 0);
  }

  Future<int> deleteLogEntry(int id) =>
      (delete(visitRouteLogs)..where((l) => l.id.equals(id))).go();
}
