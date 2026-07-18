import 'package:bouldering_companion/app.dart';
import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:bouldering_companion/core/db/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('swiping switches tabs and the bottom nav still works', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const BoulderingCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Log Visit'), findsWidgets);

    // Swipe left (leading edge to trailing edge) should move to the next tab.
    await tester.fling(find.text('Or log a past visit:'), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Routes'), findsOneWidget);

    // Swiping right should go back to the previous tab.
    await tester.fling(find.byType(Scaffold).first, const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Log Visit'), findsOneWidget);

    // Bottom nav tap still works independently of the swipe gesture.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Membership'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Membership'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
