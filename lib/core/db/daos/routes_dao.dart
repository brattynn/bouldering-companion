import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/routes_table.dart';
import '../tables/visit_route_logs_table.dart';
import '../tables/visits_table.dart';

part 'routes_dao.g.dart';

class RouteStats {
  const RouteStats({required this.totalSends, required this.totalFails});

  final int totalSends;
  final int totalFails;

  int get totalAttempts => totalSends + totalFails;

  double? get completionRate =>
      totalAttempts == 0 ? null : totalSends / totalAttempts;
}

/// A route's log entry joined with its visit date, for history display.
class RouteHistoryEntry {
  const RouteHistoryEntry({required this.log, required this.visitDate});

  final VisitRouteLog log;
  final DateTime visitDate;
}

@DriftAccessor(tables: [Routes, VisitRouteLogs, Visits])
class RoutesDao extends DatabaseAccessor<AppDatabase> with _$RoutesDaoMixin {
  RoutesDao(super.db);

  Stream<List<Route>> watchAllRoutes() {
    return (select(routes)
          ..orderBy([
            (r) => OrderingTerm(expression: r.isArchived),
            (r) => OrderingTerm(expression: r.name),
          ]))
        .watch();
  }

  Stream<Route?> watchRoute(int id) {
    return (select(
      routes,
    )..where((r) => r.id.equals(id))).watchSingleOrNull();
  }

  /// One-shot read (not a stream) for call sites that just need a snapshot,
  /// such as populating a picker list before showing a dialog.
  Future<List<Route>> getAllRoutes() {
    return (select(routes)
          ..orderBy([
            (r) => OrderingTerm(expression: r.isArchived),
            (r) => OrderingTerm(expression: r.name),
          ]))
        .get();
  }

  Future<int> insertRoute(RoutesCompanion route) => into(routes).insert(route);

  Future<bool> updateRoute(RoutesCompanion route) {
    final id = route.id.value;
    return (update(
      routes,
    )..where((r) => r.id.equals(id))).write(route).then((rows) => rows > 0);
  }

  Future<void> setArchived(int id, bool isArchived) {
    return (update(
      routes,
    )..where((r) => r.id.equals(id))).write(
      RoutesCompanion(isArchived: Value(isArchived)),
    );
  }

  Future<int> deleteRoute(int id) =>
      (delete(routes)..where((r) => r.id.equals(id))).go();

  Stream<RouteStats> watchRouteStats(int routeId) {
    final sendsSum = visitRouteLogs.sends.sum();
    final failsSum = visitRouteLogs.fails.sum();
    final query = selectOnly(visitRouteLogs)
      ..addColumns([sendsSum, failsSum])
      ..where(visitRouteLogs.routeId.equals(routeId));
    return query.watchSingle().map((row) {
      return RouteStats(
        totalSends: row.read(sendsSum) ?? 0,
        totalFails: row.read(failsSum) ?? 0,
      );
    });
  }

  Stream<List<RouteHistoryEntry>> watchRouteHistory(int routeId) {
    final query = select(visitRouteLogs).join([
      innerJoin(visits, visits.id.equalsExp(visitRouteLogs.visitId)),
    ])
      ..where(visitRouteLogs.routeId.equals(routeId))
      ..orderBy([OrderingTerm(expression: visits.date, mode: OrderingMode.desc)]);
    return query.watch().map((rows) {
      return rows
          .map(
            (row) => RouteHistoryEntry(
              log: row.readTable(visitRouteLogs),
              visitDate: row.readTable(visits).date,
            ),
          )
          .toList();
    });
  }
}
