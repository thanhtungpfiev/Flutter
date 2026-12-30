import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/currency_panel.dart';
import '../../../../helpers/segoe_ui.dart';

void main() {
  const purple = Color(0xFFBD93F9);
  const cyan = Color(0xFF8BE9FD);
  final windows = TargetPlatformVariant.only(TargetPlatform.windows);

  late List<String> picked;
  late int dismissed;

  // The codes are measured, so the glyph widths must be real.
  setUpAll(loadSegoeUi);

  setUp(() {
    picked = [];
    dismissed = 0;
  });

  Future<void> pumpPanel(
    WidgetTester tester, {
    String currency = 'EUR',
    bool isLocked = false,
    double width = 800,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = Size(width, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: CurrencyPanel(
              currency: currency,
              isLocked: isLocked,
              layout: width < 540
                  ? CryptoCardLayout.small
                  : CryptoCardLayout.medium,
              onPicked: picked.add,
              onDismissed: () => dismissed++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder tile(String code) =>
      find.ancestor(of: currencyTile(code), matching: find.byType(InkWell));

  /// The code on the tile that has the focus.
  String? focusedCode() {
    String? code;
    void visit(Element element) {
      if (element.widget case Text(:final data?)) code = data;
      element.visitChildren(visit);
    }

    FocusManager.instance.primaryFocus?.context?.visitChildElements(visit);
    return code;
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  /// The ring drawn inside the edge of the tile of [code], if any.
  BoxBorder? ringOf(WidgetTester tester, String code) {
    final box = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: tile(code),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.position == DecorationPosition.foreground,
            ),
          )
          .first,
    );
    return (box.decoration as BoxDecoration).border;
  }

  Finder purpleFill(String code) => find.ancestor(
    of: currencyTile(code),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == purple,
    ),
  );

  for (final (width, columns, size, panel) in [
    (800.0, 7, const Size(68, 48), const Size(524, 176)),
    (350.0, 5, const Size(57.2, 44), const Size(326, 260)),
  ]) {
    testWidgets('shows all 21 currencies at once and nothing scrolls, '
        '${width.toInt()} wide', (tester) async {
      await pumpPanel(tester, width: width);

      expect(find.byType(Scrollable), findsNothing);
      final panelRect = tester.getRect(find.byType(CurrencyPanel));
      expect(panelRect.size, panel);
      for (var i = 0; i < currenciesList.length; i++) {
        final rect = tester.getRect(tile(currenciesList[i]));
        expect(rect.width, moreOrLessEquals(size.width, epsilon: 0.01));
        expect(rect.height, size.height);
        expect(
          rect.left,
          moreOrLessEquals(
            panelRect.left + 12 + (i % columns) * (size.width + 4),
            epsilon: 0.01,
          ),
        );
        expect(
          rect.top,
          panelRect.top + 12 + (i ~/ columns) * (size.height + 4),
        );
        expect(
          tester.getRect(currencyTile(currenciesList[i])).width,
          lessThan(size.width),
        );
      }
    }, variant: windows);
  }

  testWidgets('fills the current currency with purple, inside the ring', (
    tester,
  ) async {
    await pumpPanel(tester);

    expect(purpleFill('EUR'), findsOneWidget);
    expect(purpleFill('GBP'), findsNothing);
    expect(
      tester.getRect(purpleFill('EUR')),
      tester.getRect(tile('EUR')).deflate(4),
    );
    expect(ringOf(tester, 'EUR'), Border.all(color: cyan, width: 2));
    expect(ringOf(tester, 'GBP'), isNull);
  }, variant: windows);

  testWidgets('grows the codes with the Windows text size until the tile is '
      'full', (tester) async {
    Future<double> widthAt(double textScale) async {
      await tester.pumpWidget(const SizedBox());
      await pumpPanel(tester, width: 350, textScale: textScale);
      return tester.getRect(currencyTile('MXN')).width;
    }

    final normal = await widthAt(1);
    expect(await widthAt(1.6), moreOrLessEquals(normal * 1.6, epsilon: 1.5));
    expect(await widthAt(2.25), moreOrLessEquals(57.2, epsilon: 0.01));
    expect(tester.getSize(tile('MXN')).height, 44);
  }, variant: windows);

  testWidgets('moves through the list with left and right and stops at AUD '
      'and ZAR', (tester) async {
    await pumpPanel(tester, currency: 'AUD', width: 350);
    expect(focusedCode(), 'AUD');

    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(focusedCode(), 'AUD');
    for (final code in currenciesList.skip(1)) {
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(focusedCode(), code);
      expect(ringOf(tester, code), isNotNull);
    }
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focusedCode(), 'ZAR');
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(focusedCode(), 'USD');
  }, variant: windows);

  testWidgets('moves by column with up and down, and down to ZAR from a full '
      'row', (tester) async {
    // Five columns: ZAR is alone on the last row.
    await pumpPanel(tester, currency: 'BRL', width: 350);

    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focusedCode(), 'BRL');
    for (final code in ['HKD', 'MXN', 'RUB', 'ZAR', 'ZAR']) {
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusedCode(), code);
    }
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focusedCode(), 'RON');

    // Seven columns, all rows full.
    await tester.pumpWidget(const SizedBox());
    await pumpPanel(tester, currency: 'BRL');
    for (final code in ['ILS', 'RON', 'RON']) {
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusedCode(), code);
    }
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focusedCode(), 'ILS');
  }, variant: windows);

  testWidgets('keeps Tab inside the panel', (tester) async {
    await pumpPanel(tester, currency: 'USD');

    await press(tester, LogicalKeyboardKey.tab);
    expect(focusedCode(), 'ZAR');
    await press(tester, LogicalKeyboardKey.tab);
    expect(focusedCode(), 'AUD');
  }, variant: windows);

  testWidgets('picks with Enter, Space and a click', (tester) async {
    await pumpPanel(tester);

    await press(tester, LogicalKeyboardKey.enter);
    // The test keyboard of Windows has no numpad Enter.
    await tester.sendKeyEvent(
      LogicalKeyboardKey.numpadEnter,
      platform: 'linux',
    );
    await tester.pump();
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.space);
    await tester.tap(currencyTile('USD'));

    expect(picked, ['EUR', 'EUR', 'GBP', 'USD']);
    await press(tester, LogicalKeyboardKey.escape);
    expect(dismissed, 1);
  }, variant: windows);

  testWidgets('does not pick while Enter is still held from opening', (
    tester,
  ) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await pumpPanel(tester);

    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(picked, isEmpty);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.enter);
    expect(picked, ['EUR']);
  }, variant: windows);

  testWidgets('keeps the arrows and Esc but picks nothing while locked', (
    tester,
  ) async {
    await pumpPanel(tester, isLocked: true);
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(
              of: currencyTile('EUR'),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      0.45,
    );

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focusedCode(), 'GBP');
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.space);
    await tester.tap(currencyTile('USD'));
    await tester.pump();

    expect(picked, isEmpty);
    expect(focusedCode(), 'GBP');
    await press(tester, LogicalKeyboardKey.escape);
    expect(dismissed, 1);
  }, variant: windows);

  testWidgets('tells a screen reader which currency is selected and when they '
      'are locked', (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpPanel(tester);

    expect(
      tester.getSemantics(currencyTile('EUR')),
      isSemantics(
        label: 'EUR',
        isButton: true,
        isSelected: true,
        isEnabled: true,
      ),
    );
    expect(
      tester.getSemantics(currencyTile('GBP')),
      isSemantics(
        label: 'GBP',
        isButton: true,
        isSelected: false,
        isEnabled: true,
      ),
    );

    await pumpPanel(tester, isLocked: true);

    expect(
      tester.getSemantics(currencyTile('GBP')),
      isSemantics(label: 'GBP', isButton: true, isEnabled: false),
    );
    semantics.dispose();
  }, variant: windows);
}
