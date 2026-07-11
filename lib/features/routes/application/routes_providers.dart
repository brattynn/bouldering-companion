import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/routes_dao.dart';
import '../../../core/db/database_provider.dart';

final routesListProvider = StreamProvider.autoDispose<List<Route>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.routesDao.watchAllRoutes();
});

final routeProvider = StreamProvider.autoDispose.family<Route?, int>((
  ref,
  id,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.routesDao.watchRoute(id);
});

final routeStatsProvider = StreamProvider.autoDispose.family<RouteStats, int>(
  (ref, id) {
    final db = ref.watch(appDatabaseProvider);
    return db.routesDao.watchRouteStats(id);
  },
);

final routeHistoryProvider = StreamProvider.autoDispose
    .family<List<RouteHistoryEntry>, int>((ref, id) {
      final db = ref.watch(appDatabaseProvider);
      return db.routesDao.watchRouteHistory(id);
    });
