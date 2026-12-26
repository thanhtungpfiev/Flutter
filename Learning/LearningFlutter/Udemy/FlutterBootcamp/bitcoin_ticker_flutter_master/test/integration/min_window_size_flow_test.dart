import 'dart:io';

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/price_card.dart';
import '../helpers/segoe_ui.dart';

/// F11 from the user's side: real DI graph from `init()`, only `http.Client`
/// and `FileSystem` are replaced. The window is set to the minimum size the
/// Windows runner enforces, read from its single source so the test follows
/// the runner. Text is measured with the real Segoe UI (docs/TESTING.md
/// section 3); the default test font is far wider and would wrap lines
/// falsely.
void main() {
  late Size minSize;
  // `vs_currencies` of every request the app sent, in order.
  late List<String> requested;

  String body(String currency, String btc, String eth, String ltc) =>
      '{"bitcoin":{"$currency":$btc},"ethereum":{"$currency":$eth},'
      '"litecoin":{"$currency":$ltc}}';

  // BTC in RUB with one digit more than today, written in 9s: the longest
  // price line the minimum size has to fit. Other coins differ and are
  // shorter on purpose.
  http.Response ok(String currency) => switch (currency) {
    'usd' => http.Response(fixture('coin_rates_usd.json'), 200),
    'rub' => http.Response(
      body('rub', '99999999.99', '345678.12', '8765.43'),
      200,
    ),
    'ron' => http.Response(body('ron', '432109.87', '15432.1', '321.09'), 200),
    'idr' => http.Response(
      body('idr', '999999999', '45678901', '1234567'),
      200,
    ),
    _ => http.Response('{}', 200),
  };

  setUpAll(() async {
    const runnerPath = 'windows/runner/flutter_window.cpp';
    final runner = File(runnerPath).readAsStringSync();
    // Same pattern as the widget test: a whole line, so a commented-out
    // copy is skipped and a second real line fails instead of being picked.
    int constant(String name) {
      final matches = RegExp(
        '^constexpr int $name = (\\d+);\$',
        multiLine: true,
      ).allMatches(runner).toList();
      if (matches.length != 1) {
        fail(
          'Expected exactly one line "constexpr int $name = <n>;" in '
          '$runnerPath.',
        );
      }
      return int.parse(matches.single.group(1)!);
    }

    minSize = Size(
      constant('kMinClientWidth').toDouble(),
      constant('kMinClientHeight').toDouble(),
    );

    await loadSegoeUi();
  });

  setUp(() async {
    requested = [];
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(
      () => MemoryFileSystem(style: FileSystemStyle.windows),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        requested.add(currency);
        return ok(currency);
      }),
    );
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final picker = find.byType(DropdownButton<String>);
  final cards = find.byType(CryptoCard);
  // The one text on a card that is a price or its placeholder.
  final priceTexts = find.descendant(
    of: cards,
    matching: find.textContaining(RegExp(r'^(\?|\d{1,3}(,\d{3})*(\.\d+)?)$')),
  );

  void setWindow(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(await createApp());
    await tester.pumpAndSettle();
  }

  /// Opens the list and picks [currency]. The list opens over the picker
  /// and, at the minimum size, cuts off the item below the selected one, so
  /// tests pick a currency listed above the current one.
  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text(currency).last);
    await tester.pumpAndSettle();
  }

  Rect window(WidgetTester tester) => Offset.zero & tester.view.physicalSize;

  bool inside(Rect outer, Rect inner) =>
      inner.left >= outer.left - 0.01 &&
      inner.top >= outer.top - 0.01 &&
      inner.right <= outer.right + 0.01 &&
      inner.bottom <= outer.bottom + 0.01;

  /// Fails unless no part of the screen can be scrolled.
  void expectNoScrolling(WidgetTester tester) {
    for (final state in tester.stateList<ScrollableState>(
      find.byType(Scrollable),
    )) {
      expect(
        state.position.maxScrollExtent,
        0,
        reason: 'the screen scrolls, so something does not fit',
      );
    }
  }

  /// Fails unless [text] is drawn whole on one line inside the window.
  void expectOneWholeLine(WidgetTester tester, Finder text) {
    final paragraph = tester.renderObject<RenderParagraph>(text);
    final label = paragraph.text.toPlainText();
    final oneLine = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    addTearDown(oneLine.dispose);
    expect(
      paragraph.size.height,
      moreOrLessEquals(oneLine.height, epsilon: 0.5),
      reason: '"$label" wraps onto more than one line',
    );
    expect(
      paragraph.size.width + 0.01,
      greaterThanOrEqualTo(oneLine.width),
      reason: '"$label" is wider than the space it gets',
    );
    expect(paragraph.didExceedMaxLines, isFalse, reason: '"$label" is cut');
    expect(
      inside(window(tester), tester.getRect(text)),
      isTrue,
      reason: '"$label" is cut by the window edge',
    );
  }

  void expectWholeScreenVisible(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(cards, findsNWidgets(3));
    expect(priceTexts, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      final card = tester.getRect(cards.at(i));
      expect(inside(window(tester), card), isTrue);
      final price = priceTexts.at(i);
      expectOneWholeLine(tester, price);
      expect(inside(card, tester.getRect(price)), isTrue);
      // A price that had to be scaled down to fit is drawn narrower than it
      // is laid out.
      expect(
        tester.getRect(price).width,
        moreOrLessEquals(
          tester.renderObject<RenderParagraph>(price).size.width,
          epsilon: 0.01,
        ),
      );
    }
    expect(
      inside(window(tester), tester.getRect(find.byType(BottomBar))),
      isTrue,
      reason: 'the bottom bar is not fully inside the window',
    );
    expectNoScrolling(tester);
  }

  group('F11 minimum window size', () {
    testWidgets('reads a sane minimum size from the Windows runner', (
      tester,
    ) async {
      expect(minSize.width, inInclusiveRange(200, 1280));
      expect(minSize.height, inInclusiveRange(200, 720));
    }, variant: windows);

    testWidgets(
      'shows the three price cards and the bar without scrolling at the '
      'minimum size when the app opens',
      (tester) async {
        setWindow(tester, minSize);

        await openApp(tester);

        expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
        expectWholeScreenVisible(tester);
      },
      variant: windows,
    );

    testWidgets('keeps the longest price, BTC in RUB, whole on one line at the '
        'minimum size', (tester) async {
      setWindow(tester, minSize);
      await openApp(tester);

      await pick(tester, 'RUB');

      expect(priceCard('BTC', '99,999,999.99', 'RUB'), findsOneWidget);
      expect(priceCard('ETH', '345,678.12', 'RUB'), findsOneWidget);
      expect(priceCard('LTC', '8,765.43', 'RUB'), findsOneWidget);
      expectWholeScreenVisible(tester);
    }, variant: windows);

    testWidgets(
      'keeps a large IDR price whole on one line at the minimum size',
      (tester) async {
        setWindow(tester, minSize);
        await openApp(tester);

        // IDR sits far above USD in the list; go through RUB first so the
        // target is close above the current currency.
        await pick(tester, 'RUB');
        await pick(tester, 'NOK');
        await pick(tester, 'IDR');

        expect(requested.last, 'idr');
        expect(priceCard('BTC', '999,999,999', 'IDR'), findsOneWidget);
        expectWholeScreenVisible(tester);
      },
      variant: windows,
    );

    testWidgets(
      'opens the currency list and picks a currency at the minimum size, '
      'loading prices for it',
      (tester) async {
        setWindow(tester, minSize);
        await openApp(tester);
        await pick(tester, 'RUB');
        requested.clear();

        await tester.tap(picker);
        await tester.pumpAndSettle();
        expect(
          find.text('RON'),
          findsWidgets,
          reason: 'the currency list did not open',
        );
        await tester.tap(find.text('RON').last);
        // Prices may still be loading here; the progress bar never
        // settles, so pump fixed steps.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(requested, ['ron']);
        expect(priceCard('BTC', '432,109.87', 'RON'), findsOneWidget);
        expect(find.textContaining('RUB'), findsNothing);
        expectWholeScreenVisible(tester);
      },
      variant: windows,
    );
  });

  group('F11 start and maximised layout', () {
    for (final size in const [Size(1280, 720), Size(1920, 1080)]) {
      testWidgets(
        'at ${size.width.toInt()}x${size.height.toInt()} puts the cards in '
        'three equal columns over the bar at the bottom, without scrolling',
        (tester) async {
          setWindow(tester, size);

          await openApp(tester);

          expect(tester.takeException(), isNull);
          expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
          expectNoScrolling(tester);
          // The bar floats 44 above the window's bottom edge; the cards end
          // 20 above it and run under the bar.
          expect(
            tester.getRect(find.byType(BottomBar)).bottom,
            moreOrLessEquals(size.height - 44),
          );
          final rects = [
            for (var i = 0; i < 3; i++) tester.getRect(cards.at(i)),
          ];
          for (final rect in rects) {
            expect(rect.top, rects.first.top);
            expect(rect.width, moreOrLessEquals(rects.first.width));
            expect(rect.bottom, moreOrLessEquals(size.height - 20));
          }
          expect(rects[0].left, 20);
          expect(rects[2].right, moreOrLessEquals(size.width - 20));
        },
        variant: windows,
      );
    }
  });
}
