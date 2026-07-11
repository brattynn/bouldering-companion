import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';

final qrSlotsProvider = StreamProvider.autoDispose<List<QrCodeSlot>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.qrSlotsDao.watchAllSlots();
});

final purchasesListProvider = StreamProvider.autoDispose<List<Purchase>>((
  ref,
) {
  final db = ref.watch(appDatabaseProvider);
  return db.purchasesDao.watchAllPurchases();
});

final purchasesTotalCentsProvider = StreamProvider.autoDispose<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.purchasesDao.watchAllTimeTotalCents();
});
