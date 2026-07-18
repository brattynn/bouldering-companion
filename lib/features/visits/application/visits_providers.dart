import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/daos/visits_dao.dart';
import '../../../core/db/database_provider.dart';

final visitsListProvider = StreamProvider.autoDispose<List<Visit>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.visitsDao.watchAllVisits();
});

final visitProvider = StreamProvider.autoDispose.family<Visit?, int>((
  ref,
  id,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.visitsDao.watchVisit(id);
});

final activeVisitProvider = StreamProvider.autoDispose<Visit?>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.visitsDao.watchActiveVisit();
});

final visitLogsProvider = StreamProvider.autoDispose
    .family<List<VisitLogEntry>, int>((ref, id) {
      final db = ref.watch(appDatabaseProvider);
      return db.visitsDao.watchVisitLogs(id);
    });

final visitCountAllTimeProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.visitsDao.watchVisitCountAllTime();
});

final totalClimbTimeProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.visitsDao.watchTotalClimbTimeMinutes();
});

final visitCountYearProvider = StreamProvider.autoDispose.family<int, int>((
  ref,
  year,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.visitsDao.watchVisitCountForYear(year);
});

typedef _YearMonth = ({int year, int month});

final visitCountMonthProvider = StreamProvider.autoDispose
    .family<int, _YearMonth>((ref, key) {
      final db = ref.watch(appDatabaseProvider);
      return db.visitsDao.watchVisitCountForMonth(key.year, key.month);
    });
