import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Scrolls the open currency list until [currency] is in it, as a user does.
/// The list lies over its button at the foot of the window, so the currencies
/// after the selected one are not even built until it scrolls.
Future<void> revealCurrency(WidgetTester tester, String currency) async {
  final list = find.byType(ListView);
  final item = find.descendant(of: list, matching: find.text(currency));
  if (item.evaluate().isEmpty) {
    final scrollable = find.descendant(
      of: list,
      matching: find.byType(Scrollable),
    );
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(item, 48, scrollable: scrollable);
  }
  await tester.ensureVisible(item);
}
