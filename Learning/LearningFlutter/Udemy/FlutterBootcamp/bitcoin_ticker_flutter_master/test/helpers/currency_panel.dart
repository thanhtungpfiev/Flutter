import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The button on the bottom bar that opens the currency panel.
final Finder currencyButton = find.descendant(
  of: find.byType(BottomBar),
  matching: find.byType(TextButton),
);

/// The tile of [code] in the open currency panel.
Finder currencyTile(String code) =>
    find.descendant(of: find.byType(CurrencyPanel), matching: find.text(code));

/// Opens the panel and picks [code], as a user does.
Future<void> pickCurrency(WidgetTester tester, String code) async {
  await tester.tap(currencyButton);
  await tester.pump();
  await tester.tap(currencyTile(code));
  await tester.pump();
}
