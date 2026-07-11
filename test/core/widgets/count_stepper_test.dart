import 'package:bouldering_companion/core/widgets/count_stepper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sends and fails buttons meet the 48x48 minimum touch target', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CountStepper(label: 'Sends', value: 0, onChanged: (_) {}),
        ),
      ),
    );

    final minusSize = tester.getSize(find.byIcon(Icons.remove));
    final plusSize = tester.getSize(find.byIcon(Icons.add));

    // The icon's own render size isn't the tappable target — check the
    // enclosing IconButton, which the theme sizes to a 48x48 minimum.
    final minusButtonSize = tester.getSize(find.byType(IconButton).first);
    final plusButtonSize = tester.getSize(find.byType(IconButton).last);

    expect(minusSize.width, greaterThan(0));
    expect(plusSize.width, greaterThan(0));
    expect(minusButtonSize.width, greaterThanOrEqualTo(48));
    expect(minusButtonSize.height, greaterThanOrEqualTo(48));
    expect(plusButtonSize.width, greaterThanOrEqualTo(48));
    expect(plusButtonSize.height, greaterThanOrEqualTo(48));
  });
}
