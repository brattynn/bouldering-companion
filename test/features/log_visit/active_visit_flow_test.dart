import 'package:bouldering_companion/app.dart';
import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:bouldering_companion/core/db/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'start a visit, add a route live, finalize, then keep editing it',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db.routesDao.insertRoute(
        RoutesCompanion.insert(name: 'Orange Traverse', vGrade: 4),
      );
      await db.routesDao.insertRoute(
        RoutesCompanion.insert(name: 'Blue Slab', vGrade: 2),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const BoulderingCompanionApp(),
        ),
      );
      await tester.pumpAndSettle();

      // No active visit yet: CTA reads "Start Visit".
      expect(find.text('Start Visit'), findsOneWidget);

      await tester.tap(find.text('Start Visit'));
      await tester.pumpAndSettle();

      // Now on the visit detail screen for the freshly-started visit.
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Finish Visit'), findsOneWidget);
      expect(
        find.text('No routes logged for this visit yet. Tap + to add one.'),
        findsOneWidget,
      );

      // Add a route live.
      await tester.tap(find.byTooltip('Add route'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orange Traverse'));
      await tester.pumpAndSettle();

      final sendsPlus = find.descendant(
        of: find.byKey(const Key('sends_stepper')),
        matching: find.byIcon(Icons.add),
      );
      await tester.tap(sendsPlus);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Orange Traverse'), findsOneWidget);
      expect(find.text('1 sends'), findsOneWidget);

      // Finalize the visit.
      await tester.tap(find.text('Finish Visit'));
      await tester.pumpAndSettle();

      expect(find.text('Finish Visit'), findsNothing);
      expect(find.text('In progress'), findsNothing);

      // Still editable after finalizing: add a second route.
      await tester.tap(find.byTooltip('Add route'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blue Slab'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Blue Slab'), findsOneWidget);

      // Back on Log Visit: no active visit anymore, CTA reverts.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Start Visit'), findsOneWidget);

      await tester.runAsync(() async {
        expect(await db.visitsDao.watchActiveVisit().first, isNull);
        expect(await db.visitsDao.watchVisitCountAllTime().first, 1);
      });

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
