import 'package:bouldering_companion/app.dart';
import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:bouldering_companion/core/db/database_provider.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart' hide Route;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'logging a past visit with a duration shows up in Total Climb Time',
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

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const BoulderingCompanionApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Duration starts unset on the Log Visit screen.
      expect(find.text('Not set'), findsOneWidget);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('duration_hours_field')), '1');
      await tester.enterText(find.byKey(const Key('duration_minutes_field')), '30');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('1h 30m'), findsOneWidget);

      // Select a route and save the visit.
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
      await tester.tap(find.widgetWithText(FilledButton, 'Save Visit (1 route)'));
      await tester.pumpAndSettle();

      // Duration field resets after saving.
      expect(find.text('Not set'), findsOneWidget);

      await tester.tap(find.text('Visits'));
      await tester.pumpAndSettle();

      expect(find.text('1h 30m'), findsOneWidget);
      expect(find.text('Total Climb Time'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets(
    "editing a finished visit's duration updates Total Climb Time",
    (tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final routeId = await db.routesDao.insertRoute(
        RoutesCompanion.insert(name: 'Orange Traverse', vGrade: 4),
      );
      await db.visitsDao.logVisit(
        date: DateTime(2020, 3, 15),
        durationMinutes: 60,
        routeLogs: [
          VisitRouteLogsCompanion.insert(
            visitId: 0,
            routeId: routeId,
            sends: const Value(1),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const BoulderingCompanionApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Visits').first);
      await tester.pumpAndSettle();

      expect(find.text('1h'), findsOneWidget); // Total Climb Time card.

      await tester.tap(find.text('1 route logged'));
      await tester.pumpAndSettle();

      expect(find.text('1h'), findsOneWidget); // Visit's own duration row.

      await tester.tap(find.text('Change').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('duration_hours_field')), '2');
      await tester.enterText(find.byKey(const Key('duration_minutes_field')), '0');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('2h'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('2h'), findsOneWidget); // Total Climb Time updated.

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
