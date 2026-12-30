import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/price_card.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/windows_theme.dart';

/// F13 (colours, price cards, layout) and the parts of F1 it changed, from the
/// user's side: real DI graph from `init()`, only `http.Client` and
/// `FileSystem` are replaced. Colours and contrast are read from what is
/// painted, widths are measured with the machine's Segoe UI.
void main() {
  // The Dracula table of F13, copied from the requirement on purpose.
  const palette = [
    Color(0xFF282A36),
    Color(0xFF21222C),
    Color(0xFF191A21),
    Color(0xFF44475A),
    Color(0xFFF8F8F2),
    Color(0xFFBD93F9),
    Color(0xFFFF79C6),
    Color(0xFF8BE9FD),
    Color(0xFF50FA7B),
    Color(0xFFFFB86C),
    Color(0xFFFF5555),
  ];
  const coins = [
    (code: 'BTC', name: 'Bitcoin', symbol: '₿', color: Color(0xFFBD93F9)),
    (code: 'ETH', name: 'Ethereum', symbol: 'Ξ', color: Color(0xFFFF79C6)),
    (code: 'LTC', name: 'Litecoin', symbol: 'Ł', color: Color(0xFF8BE9FD)),
  ];
  final symbols = {for (final coin in coins) coin.symbol};

  late bool offline;
  // While set, requests wait for it.
  Completer<void>? gate;
  late int requests;

  String body(String currency, String btc, String eth, String ltc) =>
      '{"bitcoin":{"$currency":$btc},"ethereum":{"$currency":$eth},'
      '"litecoin":{"$currency":$ltc}}';

  http.Response ok(String currency) => http.Response(switch (currency) {
    'usd' => body(currency, '46942.5', '1466', '39.36'),
    'jpy' => body(currency, '7012345.4', '218999.6', '5881'),
    // The longest price of F11 on every card.
    'rub' => body(currency, '99999999.99', '99999999.99', '99999999.99'),
    _ => '{}',
  }, 200);

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  setUp(() async {
    offline = false;
    gate = null;
    requests = 0;
    await init();
    await sl.unregister<FileSystem>();
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        requests++;
        await gate?.future;
        if (offline) throw http.ClientException('offline');
        return ok(request.url.queryParameters['vs_currencies'] ?? '');
      }),
    );
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final picker = currencyButton;
  final refresh = find.byTooltip('Refresh');
  final cards = find.byType(CryptoCard);

  void setWindow(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> openApp(WidgetTester tester, {Size? size}) async {
    if (size != null) setWindow(tester, size);
    setWindowsTheme(tester, Brightness.dark);
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await settle(tester);
    await tester.tap(currencyTile(currency));
    await settle(tester);
  }

  double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
  }

  /// Whether [color], ignoring its opacity, is a palette colour or a mix of
  /// two of them.
  bool fromPalette(Color color) {
    final c = [color.r, color.g, color.b];
    for (final a in palette) {
      for (final b in palette) {
        final from = [a.r, a.g, a.b];
        final d = [b.r - a.r, b.g - a.g, b.b - a.b];
        var dot = 0.0;
        var length = 0.0;
        for (var i = 0; i < 3; i++) {
          dot += (c[i] - from[i]) * d[i];
          length += d[i] * d[i];
        }
        final t = length == 0 ? 0.0 : (dot / length).clamp(0.0, 1.0);
        if ([
          0,
          1,
          2,
        ].every((i) => (from[i] + t * d[i] - c[i]).abs() <= 2 / 255)) {
          return true;
        }
      }
    }
    return false;
  }

  /// The colours of the text spans drawn by [paragraph].
  Set<Color> textColors(RenderParagraph paragraph) {
    final colors = <Color>{};
    void visit(InlineSpan span, Color? inherited) {
      final color = span.style?.color ?? inherited;
      if (span is TextSpan) {
        if (span.text != null) colors.add(color!);
        for (final child in span.children ?? const <InlineSpan>[]) {
          visit(child, color);
        }
      }
    }

    visit(paragraph.text, null);
    return colors;
  }

  InlineSpan hidden(InlineSpan span) {
    final text = span as TextSpan;
    return TextSpan(
      text: text.text,
      style: (text.style ?? const TextStyle()).copyWith(
        color: const Color(0x00000000),
      ),
      children: text.children?.map(hidden).toList(),
    );
  }

  /// Fails unless every colour the screen paints (fills, lines, text and
  /// icons) comes from the Dracula table. Shadows are not looked at, nor the
  /// debug banner, which a release build does not have.
  void expectOnlyDraculaColors(WidgetTester tester) {
    final canvas = TestRecordingCanvas();
    // Tests draw shadows as flat shapes; real ones are told apart by their
    // blur.
    debugDisableShadows = false;
    try {
      TestRecordingPaintingContext(
        canvas,
      ).paintChild(tester.binding.renderViews.single.child!, Offset.zero);
    } finally {
      debugDisableShadows = true;
    }
    final painted = <Color>{};
    for (final recorded in canvas.invocations) {
      for (final argument in recorded.invocation.positionalArguments) {
        if (argument is Paint &&
            argument.shader == null &&
            argument.maskFilter == null) {
          painted.add(argument.color);
        }
      }
    }
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    )) {
      painted.addAll(textColors(paragraph));
    }
    expect(painted.length, greaterThan(3), reason: 'nothing was recorded');
    expect([
      for (final color in painted)
        if (color.a > 0 && !fromPalette(color)) color,
    ], isEmpty);
  }

  /// Fails unless every text in [within] has a contrast of 4.5:1 or more with
  /// every pixel behind it. The pixels are read from a picture of the screen
  /// taken with the texts made invisible. Returns the texts checked.
  Future<Set<String>> expectReadableTexts(
    WidgetTester tester,
    Finder within,
  ) async {
    final paragraphs = tester
        .renderObjectList<RenderParagraph>(within)
        .where((paragraph) {
          final style = paragraph.text.style;
          final label = paragraph.text.toPlainText();
          return !symbols.contains(label) &&
              style?.fontFamily != 'MaterialIcons';
        })
        .toSet()
        .toList();
    final originals = [for (final p in paragraphs) p.text];
    for (final paragraph in paragraphs) {
      paragraph.text = hidden(paragraph.text);
    }
    await tester.pump();
    final view = tester.binding.renderViews.single;
    final size = tester.view.physicalSize;
    final width = size.width.toInt();
    late final ByteData pixels;
    await tester.runAsync(() async {
      final image = await (view.debugLayer! as OffsetLayer).toImage(
        Offset.zero & size,
      );
      pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
    });
    for (var i = 0; i < paragraphs.length; i++) {
      paragraphs[i].text = originals[i];
    }
    await tester.pump();

    final checked = <String>{};
    for (final paragraph in paragraphs) {
      final label = paragraph.text.toPlainText();
      final rect = MatrixUtils.transformRect(
        paragraph.getTransformTo(null),
        Offset.zero & paragraph.size,
      ).intersect(Offset.zero & size);
      final behind = <int>{};
      for (var y = rect.top.ceil(); y < rect.bottom.floor(); y++) {
        for (var x = rect.left.ceil(); x < rect.right.floor(); x++) {
          behind.add(pixels.getUint32((y * width + x) * 4));
        }
      }
      expect(behind, isNotEmpty, reason: '"$label" is off the screen');
      for (final color in textColors(paragraph)) {
        for (final rgba in behind) {
          final background = Color(0xFF000000 | (rgba >> 8));
          expect(
            contrast(Color.alphaBlend(color, background), background),
            greaterThanOrEqualTo(4.5),
            reason: '"$label" $color on $background',
          );
        }
      }
      checked.add(label.replaceAll('\n', ' '));
    }
    return checked;
  }

  /// The texts of the screen that nothing lies on top of.
  Finder visibleTexts() => find.byType(RichText).hitTestable();

  /// The texts of the screen except a picker that is locked.
  Finder unlockedTexts(WidgetTester tester) {
    final locked = find
        .descendant(of: picker, matching: find.byType(RichText))
        .evaluate()
        .toSet();
    final isLocked = tester.widget<TextButton>(picker).onPressed == null;
    final all = visibleTexts().evaluate().toSet();
    return find.byElementPredicate(
      (element) =>
          all.contains(element) && !(isLocked && locked.contains(element)),
    );
  }

  Future<void> expectDraculaAndReadable(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    expectOnlyDraculaColors(tester);
    final checked = await expectReadableTexts(tester, unlockedTexts(tester));
    expect(checked, containsAll(['Bitcoin', 'BTC', 'Ethereum', 'LTC']));
  }

  group('F13 colours', () {
    for (final size in const [
      Size(1280, 720),
      Size(700, 600),
      Size(350, 470),
    ]) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('paints only Dracula colours with readable text at $at '
          'while opening, loaded, reloading and after an error', (
        tester,
      ) async {
        gate = Completer<void>();
        await openApp(tester, size: size);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        await expectDraculaAndReadable(tester);

        gate!.complete();
        gate = null;
        await settle(tester);
        expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
        await expectDraculaAndReadable(tester);

        gate = Completer<void>();
        await tester.tap(refresh);
        await settle(tester);
        await expectDraculaAndReadable(tester);

        offline = true;
        gate!.complete();
        gate = null;
        await settle(tester);
        expect(find.text('No internet connection'), findsOneWidget);
        await expectDraculaAndReadable(tester);
        final checked = await expectReadableTexts(tester, visibleTexts());
        expect(checked, containsAll(['No internet connection', 'Retry']));
      }, variant: windows);

      testWidgets('keeps Dracula colours and readable text in the open '
          'currency list at $at', (tester) async {
        await openApp(tester, size: size);

        await tester.tap(picker);
        await settle(tester);

        expectOnlyDraculaColors(tester);
        final checked = await expectReadableTexts(
          tester,
          find
              .descendant(
                of: find.byType(CurrencyPanel),
                matching: find.byType(RichText),
              )
              .hitTestable(),
        );
        expect(checked, contains('USD'));
      }, variant: windows);
    }

    testWidgets('keeps the Refresh tooltip in Dracula colours and readable', (
      tester,
    ) async {
      await openApp(tester, size: const Size(1280, 720));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(tester.getCenter(refresh));
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);

      expectOnlyDraculaColors(tester);
      final tooltip = find.descendant(
        of: find.text('Refresh'),
        matching: find.byType(RichText),
      );
      expect(await expectReadableTexts(tester, tooltip), {'Refresh'});
    }, variant: windows);

    for (final size in const [Size(1280, 720), Size(350, 470)]) {
      testWidgets('gives BTC purple, ETH pink and LTC cyan at '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await openApp(tester, size: size);

        for (final coin in coins) {
          final code = tester.renderObject<RenderParagraph>(
            find.descendant(of: cards, matching: find.text(coin.code)),
          );
          expect(textColors(code), {coin.color}, reason: coin.code);
        }
      }, variant: windows);
    }
  });

  group('F13 price cards', () {
    Finder cardOf(String code) =>
        find.ancestor(of: find.text(code), matching: cards);

    /// The size the text is drawn at, after any scaling to fit.
    double drawnSize(WidgetTester tester, Element element) {
      final finder = find.byElementPredicate((e) => e == element);
      final paragraph = element.renderObject! as RenderParagraph;
      return paragraph.textScaler.scale(paragraph.text.style!.fontSize!) *
          tester.getRect(finder).height /
          paragraph.size.height;
    }

    for (final size in const [
      Size(1280, 720),
      Size(700, 600),
      Size(350, 470),
    ]) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('shows name, code, price and currency apart on one card per '
          'coin, the price being the largest, at $at', (tester) async {
        await openApp(tester, size: size);

        expect(cards, findsNWidgets(3));
        const prices = ['46,942.50', '1,466.00', '39.36'];
        for (var i = 0; i < 3; i++) {
          final card = cardOf(coins[i].code);
          expect(card, findsOneWidget);
          for (final text in [coins[i].name, prices[i], 'USD']) {
            expect(
              find.descendant(of: card, matching: find.text(text)),
              findsOneWidget,
              reason: '${coins[i].code} card: $text',
            );
          }
          final price = find
              .descendant(of: card, matching: find.text(prices[i]))
              .evaluate()
              .single;
          final priceSize = drawnSize(
            tester,
            find
                .descendant(
                  of: find.byElementPredicate((e) => e == price),
                  matching: find.byType(RichText),
                )
                .evaluate()
                .single,
          );
          for (final other in [coins[i].name, coins[i].code, 'USD']) {
            final element = find
                .descendant(
                  of: find.descendant(of: card, matching: find.text(other)),
                  matching: find.byType(RichText),
                )
                .evaluate()
                .single;
            expect(
              priceSize,
              greaterThan(drawnSize(tester, element)),
              reason: 'price against $other',
            );
          }
        }
        expect(find.textContaining('='), findsNothing);
      }, variant: windows);

      testWidgets('has an opaque card background at $at', (tester) async {
        await openApp(tester, size: size);

        for (var i = 0; i < 3; i++) {
          final canvas = TestRecordingCanvas();
          final box = tester.renderObject<RenderBox>(cards.at(i));
          TestRecordingPaintingContext(canvas).paintChild(box, Offset.zero);
          final background = canvas.invocations
              .expand((r) => r.invocation.positionalArguments)
              .whereType<Paint>()
              .first;
          expect(background.color.a, 1);
        }
      }, variant: windows);
    }

    testWidgets('shows ? in place of each price while there is none', (
      tester,
    ) async {
      offline = true;
      await openApp(tester, size: const Size(1280, 720));

      for (final coin in coins) {
        expect(priceCard(coin.code, '?', 'USD'), findsOneWidget);
        expect(
          find.descendant(
            of: cardOf(coin.code),
            matching: find.text(coin.name),
          ),
          findsOneWidget,
        );
      }
    }, variant: windows);

    for (final size in const [Size(1280, 720), Size(350, 470)]) {
      testWidgets('draws a coin symbol that a screen reader skips at '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        final semantics = tester.ensureSemantics();
        await openApp(tester, size: size);

        final spoken = StringBuffer();
        void visit(SemanticsNode node) {
          spoken.writeln(node.label);
          spoken.writeln(node.value);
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
        for (final coin in coins) {
          expect(
            find.descendant(
              of: cardOf(coin.code),
              matching: find.text(coin.symbol),
            ),
            findsOneWidget,
          );
          expect(spoken.toString(), isNot(contains(coin.symbol)));
          expect(spoken.toString(), contains(coin.name));
        }
        expect(spoken.toString(), contains('46,942.50'));
        semantics.dispose();
      }, variant: windows);
    }
  });

  group('F1 number format on the cards', () {
    testWidgets('groups thousands and drops the decimals for JPY', (
      tester,
    ) async {
      await openApp(tester);

      await pick(tester, 'JPY');

      expect(priceCard('BTC', '7,012,345', 'JPY'), findsOneWidget);
      expect(priceCard('ETH', '219,000', 'JPY'), findsOneWidget);
      expect(priceCard('LTC', '5,881', 'JPY'), findsOneWidget);
    }, variant: windows);
  });

  group('F13 layout', () {
    const longest = '99,999,999.99';
    final prices = find.descendant(of: cards, matching: find.text(longest));

    /// `true` for three columns, `false` for three rows; fails otherwise.
    bool isColumns(WidgetTester tester) {
      final rects = [for (var i = 0; i < 3; i++) tester.getRect(cards.at(i))];
      bool same(double Function(Rect) of) =>
          rects.every((r) => (of(r) - of(rects.first)).abs() < 0.01);
      final columns =
          same((r) => r.top) &&
          rects[0].right <= rects[1].left &&
          rects[1].right <= rects[2].left;
      final rows =
          same((r) => r.left) &&
          rects[0].bottom <= rects[1].top &&
          rects[1].bottom <= rects[2].top;
      expect(columns != rows, isTrue, reason: 'neither: $rects');
      return columns;
    }

    /// Fails unless the longest price is on one line, whole, at full size and
    /// inside its card. Returns its font size.
    double expectLongestPriceWhole(WidgetTester tester) {
      expect(tester.takeException(), isNull);
      expect(prices, findsNWidgets(3));
      final sizes = <double>{};
      for (var i = 0; i < 3; i++) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: prices.at(i), matching: find.byType(RichText)),
        );
        final oneLine = TextPainter(
          text: paragraph.text,
          textDirection: paragraph.textDirection,
          textScaler: paragraph.textScaler,
        )..layout();
        addTearDown(oneLine.dispose);
        final rect = tester.getRect(prices.at(i));
        final card = tester.getRect(cards.at(i));
        expect(paragraph.size.height, closeTo(oneLine.height, 0.5));
        expect(rect.width, closeTo(oneLine.width, 0.5), reason: 'shrunk');
        expect(rect.left, greaterThanOrEqualTo(card.left));
        expect(rect.right, lessThanOrEqualTo(card.right));
        sizes.add(paragraph.text.style!.fontSize!);
      }
      return sizes.single;
    }

    Future<void> openInRub(WidgetTester tester, Size size) async {
      await openApp(tester, size: const Size(1280, 720));
      await pick(tester, 'RUB');
      tester.view.physicalSize = size;
      await settle(tester);
    }

    // The thresholds of docs/UI_GUIDELINES.md, "Cửa sổ".
    for (final (scale, threshold) in [(1.0, 1160.0), (1.25, 1397.0)]) {
      testWidgets('changes from rows to columns at ${threshold.toInt()} px, '
          'the longest price whole on both sides, at text size $scale', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openInRub(tester, Size(threshold, 720));

        expect(isColumns(tester), isTrue);
        final large = expectLongestPriceWhole(tester);

        tester.view.physicalSize = Size(threshold - 1, 720);
        await settle(tester);
        expect(isColumns(tester), isFalse);
        expect(expectLongestPriceWhole(tester), lessThan(large));
      }, variant: windows);
    }

    testWidgets('keeps the longest price whole at every width from 350 to '
        '1920 while the user resizes, without reloading', (tester) async {
      await openInRub(tester, const Size(350, 720));
      final loaded = requests;

      var wasColumns = false;
      for (var width = 350.0; width <= 1920; width += 10) {
        tester.view.physicalSize = Size(width, 720);
        await tester.pump();
        final columns = isColumns(tester);
        expect(columns || !wasColumns, isTrue, reason: 'back to rows: $width');
        wasColumns = columns;
        expectLongestPriceWhole(tester);
      }
      expect(wasColumns, isTrue);
      expect(requests, loaded);
    }, variant: windows);

    for (final size in const [Size(1280, 250), Size(700, 250)]) {
      testWidgets('scrolls until no card is covered when the window is only '
          '${size.height.toInt()} px tall and ${size.width.toInt()} wide', (
        tester,
      ) async {
        await openApp(tester, size: size);
        expect(tester.takeException(), isNull);

        // As a user would: ensureVisible scrolls even a locked scroll view.
        // The bar does not scroll, so the drag starts above it.
        await tester.dragFrom(
          Offset(size.width / 2, size.height / 3),
          const Offset(0, -600),
        );
        await settle(tester);

        final barTop = tester.getRect(find.byType(BottomBar)).top;
        for (var i = 0; i < 3; i++) {
          expect(tester.getRect(cards.at(i)).bottom, lessThanOrEqualTo(barTop));
        }
        expect(picker.hitTestable(), findsOneWidget);
      }, variant: windows);
    }
  });
}
