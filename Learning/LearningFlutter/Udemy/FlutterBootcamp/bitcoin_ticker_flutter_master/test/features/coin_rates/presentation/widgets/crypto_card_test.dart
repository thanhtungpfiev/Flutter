import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    String coin = 'BTC',
    String price = '46,942.50',
    CryptoCardLayout layout = CryptoCardLayout.wide,
    Brightness brightness = Brightness.dark,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: appTheme(brightness),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 362,
              height: 500,
              child: CryptoCard(
                cryptoCurrency: coin,
                price: price,
                currency: 'USD',
                layout: layout,
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.renderObject<RenderParagraph>(find.text(text)).text.style!;

  testWidgets('shows the name, code, price and currency as separate texts', (
    tester,
  ) async {
    await pumpCard(tester);

    for (final text in ['Bitcoin', 'BTC', '46,942.50', 'USD']) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.textContaining('='), findsNothing);
  });

  testWidgets('shows ? where the price goes', (tester) async {
    await pumpCard(tester, price: '?');

    expect(find.text('?'), findsOneWidget);
    expect(find.text('USD'), findsOneWidget);
  });

  for (final layout in CryptoCardLayout.values) {
    testWidgets(
      'makes the price the largest text on the card, ${layout.name}',
      (tester) async {
        await pumpCard(tester, layout: layout);

        final price = styleOf(tester, '46,942.50').fontSize!;
        for (final text in ['Bitcoin', 'BTC', 'USD']) {
          expect(price, greaterThan(styleOf(tester, text).fontSize!));
        }
      },
    );
  }

  for (final (layout, opacity, radius) in const [
    (CryptoCardLayout.wide, 0.5, 28.0),
    (CryptoCardLayout.medium, 0.25, 22.0),
    (CryptoCardLayout.small, 0.25, 22.0),
    (CryptoCardLayout.stacked, 0.25, 22.0),
  ]) {
    testWidgets('draws a bold faded symbol and rounded corners, '
        '${layout.name}', (tester) async {
      await pumpCard(tester, layout: layout);

      final symbol = styleOf(tester, '₿');
      expect(symbol.color!.a, moreOrLessEquals(opacity, epsilon: 0.005));
      expect(symbol.fontWeight, FontWeight.w700);
      final card = tester.widget<Material>(
        find.descendant(
          of: find.byType(CryptoCard),
          matching: find.byType(Material),
        ),
      );
      expect(card.borderRadius, BorderRadius.circular(radius));
    });
  }

  testWidgets('keeps the space under the bar empty', (tester) async {
    Future<Rect> symbolBox({double barOverlap = 0}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.dark),
          home: Center(
            child: SizedBox(
              width: 362,
              height: 500,
              child: CryptoCard(
                cryptoCurrency: 'BTC',
                price: '46,942.50',
                currency: 'USD',
                layout: CryptoCardLayout.wide,
                barOverlap: barOverlap,
              ),
            ),
          ),
        ),
      );
      return tester.getRect(find.byType(CustomSingleChildLayout));
    }

    final card = await symbolBox().then(
      (_) => tester.getRect(find.byType(CryptoCard)),
    );
    expect((await symbolBox()).bottom, card.bottom);
    expect((await symbolBox(barOverlap: 88)).bottom, card.bottom - 88);
  });

  testWidgets('reads as one line to a screen reader and skips the symbol', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCard(tester);

    expect(
      tester.getSemantics(find.byType(CryptoCard)),
      matchesSemantics(label: 'Bitcoin, BTC, 46,942.50, USD'),
    );
    expect(find.bySemanticsLabel('₿'), findsNothing);
    semantics.dispose();
  });

  testWidgets('knows the name, symbol and colour of every coin the app shows', (
    tester,
  ) async {
    const expected = {
      'BTC': ('Bitcoin', '₿', Color(0xFFBD93F9)),
      'ETH': ('Ethereum', 'Ξ', Color(0xFFFF79C6)),
      'LTC': ('Litecoin', 'Ł', Color(0xFF8BE9FD)),
    };

    for (final coin in cryptoList) {
      await pumpCard(tester, coin: coin);

      final (name, symbol, colour) = expected[coin]!;
      expect(find.text(name), findsOneWidget);
      expect(find.text(symbol), findsOneWidget);
      expect(styleOf(tester, coin).color, colour);
      expect(styleOf(tester, symbol).color!.withValues(alpha: 1), colour);
    }
  });

  for (final (layout, opacity) in const [
    (CryptoCardLayout.wide, 0.5),
    (CryptoCardLayout.medium, 0.25),
    (CryptoCardLayout.small, 0.25),
    (CryptoCardLayout.stacked, 0.25),
  ]) {
    testWidgets('gives each coin its Alucard colour and a faded symbol in the '
        'light theme, ${layout.name}', (tester) async {
      const expected = {
        'BTC': ('₿', Color(0xFF644AC9)),
        'ETH': ('Ξ', Color(0xFFA3144D)),
        'LTC': ('Ł', Color(0xFF036A96)),
      };

      for (final coin in cryptoList) {
        await pumpCard(
          tester,
          coin: coin,
          layout: layout,
          brightness: Brightness.light,
        );
        // The theme of the pump before fades into this one.
        await tester.pumpAndSettle();

        final (symbol, colour) = expected[coin]!;
        expect(styleOf(tester, coin).color, colour);
        expect(
          styleOf(tester, symbol).color,
          colour.withValues(alpha: opacity),
        );
      }
    });
  }
}
