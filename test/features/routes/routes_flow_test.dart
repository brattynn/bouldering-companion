import 'package:bouldering_companion/app.dart';
import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:bouldering_companion/core/db/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('add, view, edit, and archive a route end-to-end', (
    tester,
  ) async {
    // Use a tall viewport so the whole edit form (image + name + grade
    // chips + notes + save) fits without scrolling — StatefulShellRoute
    // keeps prior screens' Scrollables mounted underneath, which makes
    // finder-based scrolling ambiguous, and this sidesteps it entirely.
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const BoulderingCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to the Routes tab.
    await tester.tap(find.text('Routes'));
    await tester.pumpAndSettle();
    expect(find.text('No active routes yet. Add one to get started.'), findsOneWidget);

    // Add a new route.
    await tester.tap(find.byTooltip('Add route'));
    await tester.pumpAndSettle();
    expect(find.text('New Route'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Orange Traverse',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'V4'));
    await tester.pump();
    await tester.enterText(
      find.byType(TextFormField).last,
      'Crimpy start, big move to the jug.',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    // Back on the list, the new route should appear.
    expect(find.text('Orange Traverse'), findsOneWidget);
    expect(find.text('V4'), findsOneWidget);

    // Open the route detail screen.
    await tester.tap(find.text('Orange Traverse'));
    await tester.pumpAndSettle();
    expect(find.text('No visits logged for this route yet.'), findsOneWidget);
    expect(find.text('Crimpy start, big move to the jug.'), findsOneWidget);

    // Edit: archive the route.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Edit Route'), findsOneWidget);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Archived'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    // Back on detail screen, archived badge should now show.
    expect(find.text('Archived'), findsOneWidget);

    // Confirm it still shows under the Archived filter, not Active.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Orange Traverse'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Orange Traverse'), findsOneWidget);

    // Dispose the widget tree (and its Drift stream subscriptions) while
    // still inside the test body, then pump once more so the zero-duration
    // cleanup timer Drift schedules on stream cancellation fires before the
    // framework's "no pending timers" teardown check runs.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
