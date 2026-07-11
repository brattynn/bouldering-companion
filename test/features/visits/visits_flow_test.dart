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
    'view, edit, add-route to, and delete a visit end-to-end',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final orangeId = await db.routesDao.insertRoute(
        RoutesCompanion.insert(name: 'Orange Traverse', vGrade: 4),
      );
      await db.routesDao.insertRoute(
        RoutesCompanion.insert(name: 'Blue Slab', vGrade: 2),
      );
      await db.visitsDao.logVisit(
        date: DateTime(2020, 3, 15),
        routeLogs: [
          VisitRouteLogsCompanion.insert(
            visitId: 0,
            routeId: orangeId,
            sends: const Value(2),
            fails: const Value(1),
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

      // Navigate to the Visits tab.
      await tester.tap(find.text('Visits'));
      await tester.pumpAndSettle();

      expect(find.text('March 2020'), findsOneWidget);
      expect(find.text('1 route logged'), findsOneWidget);

      // Open the visit detail screen.
      await tester.tap(find.text('1 route logged'));
      await tester.pumpAndSettle();

      expect(find.text('Orange Traverse'), findsOneWidget);
      expect(find.text('2 sends'), findsOneWidget);
      expect(find.text('1 fails'), findsOneWidget);

      // Edit the existing log entry: bump sends to 3.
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

      expect(find.text('3 sends'), findsOneWidget);

      // Add Blue Slab to this visit via the FAB.
      await tester.tap(find.byTooltip('Add route'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blue Slab'));
      await tester.pumpAndSettle();

      final addSendsPlus = find.descendant(
        of: find.byKey(const Key('sends_stepper')),
        matching: find.byIcon(Icons.add),
      );
      await tester.tap(addSendsPlus);
      await tester.pump();
      await tester.tap(addSendsPlus);
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Blue Slab'), findsOneWidget);
      expect(find.text('2 sends'), findsOneWidget);

      // Remove Blue Slab from the visit via swipe-to-dismiss.
      await tester.drag(find.text('Blue Slab'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Blue Slab'), findsNothing);
      expect(find.text('Orange Traverse'), findsOneWidget);

      // Delete the whole visit from the AppBar.
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      // Back on the (now empty) Visits list.
      expect(
        find.text('No visits logged yet. Head to Log Visit to add one.'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
