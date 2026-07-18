import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test('seeds exactly 6 QR code slots on create', () async {
    final slots = await db.qrSlotsDao.watchAllSlots().first;
    expect(slots.length, 6);
    expect(slots.map((s) => s.slotIndex), containsAll([1, 2, 3, 4, 5, 6]));
  });

  test('route stats aggregate sends/fails across visits', () async {
    final routeId = await db.routesDao.insertRoute(
      RoutesCompanion.insert(name: 'Orange Traverse', vGrade: 4),
    );

    await db.visitsDao.logVisit(
      date: DateTime(2026, 1, 5),
      routeLogs: [
        VisitRouteLogsCompanion.insert(
          visitId: 0, // overwritten by logVisit
          routeId: routeId,
          sends: const Value(2),
          fails: const Value(3),
        ),
      ],
    );
    await db.visitsDao.logVisit(
      date: DateTime(2026, 1, 12),
      routeLogs: [
        VisitRouteLogsCompanion.insert(
          visitId: 0,
          routeId: routeId,
          sends: const Value(1),
          fails: const Value(0),
        ),
      ],
    );

    final stats = await db.routesDao.watchRouteStats(routeId).first;
    expect(stats.totalSends, 3);
    expect(stats.totalFails, 3);
    expect(stats.totalAttempts, 6);
    expect(stats.completionRate, closeTo(0.5, 0.0001));

    final history = await db.routesDao.watchRouteHistory(routeId).first;
    expect(history.length, 2);
    // Most recent visit first.
    expect(history.first.visitDate, DateTime(2026, 1, 12));
  });

  test('visit counts aggregate by all-time/year/month', () async {
    await db.visitsDao.logVisit(date: DateTime(2025, 12, 20), routeLogs: []);
    await db.visitsDao.logVisit(date: DateTime(2026, 1, 3), routeLogs: []);
    await db.visitsDao.logVisit(date: DateTime(2026, 1, 20), routeLogs: []);

    expect(await db.visitsDao.watchVisitCountAllTime().first, 3);
    expect(await db.visitsDao.watchVisitCountForYear(2026).first, 2);
    expect(await db.visitsDao.watchVisitCountForMonth(2026, 1).first, 2);
    expect(await db.visitsDao.watchVisitCountForMonth(2025, 12).first, 1);
  });

  test('purchases all-time total sums amountCents', () async {
    await db.purchasesDao.insertPurchase(
      PurchasesCompanion.insert(
        amountCents: 5000,
        description: 'Day pass',
        date: DateTime(2026, 2, 1),
      ),
    );
    await db.purchasesDao.insertPurchase(
      PurchasesCompanion.insert(
        amountCents: 12000,
        description: 'Chalk bag',
        date: DateTime(2026, 2, 10),
      ),
    );

    expect(await db.purchasesDao.watchAllTimeTotalCents().first, 17000);
  });

  test('qr slot update never inserts/deletes rows', () async {
    await db.qrSlotsDao.updateSlot(
      slotIndex: 1,
      memberName: 'Alex',
      imagePath: const Value('qr_1.png'),
    );

    final slots = await db.qrSlotsDao.watchAllSlots().first;
    expect(slots.length, 6);
    final slotOne = slots.firstWhere((s) => s.slotIndex == 1);
    expect(slotOne.memberName, 'Alex');
    expect(slotOne.imagePath, 'qr_1.png');
  });
}
