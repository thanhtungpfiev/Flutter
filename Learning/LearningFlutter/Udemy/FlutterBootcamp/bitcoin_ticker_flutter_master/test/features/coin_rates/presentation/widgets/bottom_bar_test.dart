import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const label = 'Prices from 24 Dec, 14:05:32 GMT+7';

  Future<void> pumpBar(
    WidgetTester tester, {
    required bool isFresh,
    bool isPanelOpen = false,
  }) {
    final currencyFocus = FocusNode();
    final refreshFocus = FocusNode();
    addTearDown(currencyFocus.dispose);
    addTearDown(refreshFocus.dispose);
    return tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: BottomBar(
              currency: 'USD',
              priceTime: label,
              isFresh: isFresh,
              isLoading: false,
              layout: CryptoCardLayout.medium,
              currencyFocus: currencyFocus,
              refreshFocus: refreshFocus,
              isPanelOpen: isPanelOpen,
              showsCurrencyRing: false,
              onCurrencyPressed: () {},
              onRefresh: () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('marks old prices with a triangle, not only a colour', (
    tester,
  ) async {
    await pumpBar(tester, isFresh: true);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);

    await pumpBar(tester, isFresh: false);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsNothing);
  });

  testWidgets('points the arrow down while the panel is open', (tester) async {
    await pumpBar(tester, isFresh: true);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);

    await pumpBar(tester, isFresh: true, isPanelOpen: true);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
  });

  testWidgets('hides the clock from a screen reader and names the triangle '
      'and the currency button', (tester) async {
    final semantics = tester.ensureSemantics();

    /// Every label a screen reader is given.
    String spoken() {
      final labels = StringBuffer();
      void visit(SemanticsNode node) {
        labels.writeln(node.label);
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(
        tester
            .binding
            .renderViews
            .single
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!,
      );
      return labels.toString();
    }

    await pumpBar(tester, isFresh: true);
    expect(spoken(), contains(label));
    expect(spoken(), contains('Currency USD'));
    expect(spoken(), isNot(contains('Not the latest prices')));
    expect(spoken().toLowerCase(), isNot(contains('schedule')));

    await pumpBar(tester, isFresh: false);
    expect(spoken(), contains('Not the latest prices'));
    semantics.dispose();
  });
}
