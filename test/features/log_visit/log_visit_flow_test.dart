import 'package:bouldering_companion/app.dart';
import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:bouldering_companion/core/db/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('log a visit against two routes updates counts and stats', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final orangeId = await db.routesDao.insertRoute(
      RoutesCompanion.insert(name: 'Orange Traverse', vGrade: 4),
    );
    final blueId = await db.routesDao.insertRoute(
      RoutesCompanion.insert(name: 'Blue Slab', vGrade: 2),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const BoulderingCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Starts on the Log Visit tab by default, with both routes listed.
    expect(find.text('Log Visit'), findsWidgets);
    expect(find.text('Orange Traverse'), findsOneWidget);
    expect(find.text('Blue Slab'), findsOneWidget);

    // Log 2 sends / 1 fail against Orange Traverse.
    await tester.tap(find.text('Orange Traverse'));
    await tester.pumpAndSettle();

    final sendsPlus = find.descendant(
      of: find.byKey(const Key('sends_stepper')),
      matching: find.byIcon(Icons.add),
    );
    await tester.tap(sendsPlus);
    await tester.pump();
    await tester.tap(sendsPlus);
    await tester.pump();

    final failsPlus = find.descendant(
      of: find.byKey(const Key('fails_stepper')),
      matching: find.byIcon(Icons.add),
    );
    await tester.tap(failsPlus);
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    // Tile now shows the logged counts.
    expect(find.text('2 sends'), findsOneWidget);
    expect(find.text('1 fails'), findsOneWidget);

    // Save the visit.
    await tester.tap(
      find.widgetWithText(FilledButton, 'Save Visit (1 route)'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Visit logged.'), findsOneWidget);
    expect(find.text('Select routes to log'), findsOneWidget);
    // Draft cleared: no more per-tile summary chips.
    expect(find.text('2 sends'), findsNothing);

    // Raw DB stream reads depend on real timers Drift schedules internally,
    // which never fire inside testWidgets' fake-async zone unless driven by
    // tester.pump() — runAsync escapes to real async for this direct check.
    await tester.runAsync(() async {
      expect(await db.visitsDao.watchVisitCountAllTime().first, 1);
      final stats = await db.routesDao.watchRouteStats(orangeId).first;
      expect(stats.totalSends, 2);
      expect(stats.totalFails, 1);
      final blueStats = await db.routesDao.watchRouteStats(blueId).first;
      expect(blueStats.totalAttempts, 0);
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
