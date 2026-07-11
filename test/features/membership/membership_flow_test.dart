import 'package:bouldering_companion/app.dart';
import 'package:bouldering_companion/core/db/app_database.dart';
import 'package:bouldering_companion/core/db/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'shows 6 QR slots and supports add/edit/delete purchases with a running total',
    (tester) async {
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

      // Navigate to the Membership tab.
      await tester.tap(find.text('Membership'));
      await tester.pumpAndSettle();

      // 6 fixed QR slots, all empty initially.
      expect(find.byType(TextField), findsNWidgets(6));
      expect(find.text('Add QR'), findsNWidgets(6));

      expect(find.text('No purchases logged yet.'), findsOneWidget);
      expect(find.text(r'$0.00'), findsOneWidget);

      // Add a purchase. The dialog is scoped explicitly since the 6 QR
      // slot TextFields remain mounted behind the AlertDialog overlay.
      await tester.tap(find.byTooltip('Add purchase'));
      await tester.pumpAndSettle();
      expect(find.text('Add Purchase'), findsOneWidget);

      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogFields.first, 'Day Pass');
      await tester.enterText(dialogFields.last, '15.00');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Day Pass'), findsOneWidget);
      expect(find.text(r'$15.00'), findsNWidgets(2)); // tile + total header

      // Edit the purchase: bump the amount.
      await tester.tap(find.text('Day Pass'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Purchase'), findsOneWidget);

      final editDialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(editDialogFields.last, '20.00');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text(r'$20.00'), findsNWidgets(2));
      expect(find.text(r'$15.00'), findsNothing);

      // Delete the purchase via swipe-to-dismiss.
      await tester.drag(find.text('Day Pass'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('No purchases logged yet.'), findsOneWidget);
      expect(find.text(r'$0.00'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
