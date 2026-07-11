import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/purchases_table.dart';

part 'purchases_dao.g.dart';

@DriftAccessor(tables: [Purchases])
class PurchasesDao extends DatabaseAccessor<AppDatabase>
    with _$PurchasesDaoMixin {
  PurchasesDao(super.db);

  Stream<List<Purchase>> watchAllPurchases() {
    return (select(
      purchases,
    )..orderBy([(p) => OrderingTerm(expression: p.date, mode: OrderingMode.desc)]))
        .watch();
  }

  Stream<int> watchAllTimeTotalCents() {
    final totalExp = purchases.amountCents.sum();
    final query = selectOnly(purchases)..addColumns([totalExp]);
    return query.watchSingle().map((row) => row.read(totalExp) ?? 0);
  }

  Future<int> insertPurchase(PurchasesCompanion purchase) =>
      into(purchases).insert(purchase);

  Future<bool> updatePurchase(PurchasesCompanion purchase) {
    final id = purchase.id.value;
    return (update(purchases)..where((p) => p.id.equals(id)))
        .write(purchase)
        .then((rows) => rows > 0);
  }

  Future<int> deletePurchase(int id) =>
      (delete(purchases)..where((p) => p.id.equals(id))).go();
}
