import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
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

/// F13 (bottom bar, error notice, glass, scrolling) from the user's side: real
/// DI graph from `init()`, only `http.Client`, `FileSystem` and `Clock` are
/// replaced. Widths are measured with the machine's Segoe UI.

enum Api { ok, offline, silent, rateLimit, serverError, garbage }

void main() {
  const foreground = Color(0xFFF8F8F2);
  const offlineMessage = 'No internet connection';
  const messages = {
    Api.offline: offlineMessage,
    Api.silent: 'Request timed out',
    Api.rateLimit: 'Too many requests, try again in a minute',
    Api.serverError: 'Failed to load coin rates',
    Api.garbage: 'Unexpected response from CoinGecko',
  };
  const prices =
      '{"bitcoin":{"usd":99999999.99},"ethereum":{"usd":1466},'
      '"litecoin":{"usd":39.36}}';

  late Api api;
  // While set, requests wait for it.
  Completer<void>? gate;
  late int requests;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  setUp(() async {
    api = Api.ok;
    gate = null;
    requests = 0;
    await init();
    await sl.unregister<FileSystem>();
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => DateTime(2026, 5, 28, 20, 8, 48),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        requests++;
        await gate?.future;
        return switch (api) {
          Api.ok => http.Response(prices, 200),
          Api.offline => throw http.ClientException('offline'),
          Api.silent => await Completer<http.Response>().future,
          Api.rateLimit => http.Response('slow down', 429),
          Api.serverError => http.Response('boom', 500),
          Api.garbage => http.Response('<html>', 200),
        };
      }),
    );
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final bar = find.byType(BottomBar);
  final notice = find.byType(ErrorNotice);
  final cards = find.byType(CryptoCard);
  final picker = currencyButton;
  final refresh = find.byTooltip('Refresh');
  final retry = find.widgetWithText(TextButton, 'Retry');
  final label = find.textContaining('Prices from');
  final progress = find.byType(LinearProgressIndicator);

  /// The glass the [content] lies on.
  Finder glassOf(Finder content) =>
      find.ancestor(of: content, matching: find.byType(BackdropFilter));

  Rect barRect(WidgetTester tester) => tester.getRect(glassOf(picker));
  Rect noticeRect(WidgetTester tester) => tester.getRect(glassOf(retry));

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  void setWindow(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> openApp(
    WidgetTester tester, {
    Size size = const Size(1280, 720),
    double textScale = 1,
  }) async {
    setWindow(tester, size, textScale: textScale);
    setWindowsTheme(tester, Brightness.dark);
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

  Future<void> tapRefresh(WidgetTester tester) async {
    await tester.tap(refresh);
    await settle(tester);
  }

  /// Turns the mouse wheel over the upper part of the window to the very end.
  Future<void> scrollToEnd(WidgetTester tester) async {
    final mouse = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(Offset(tester.view.physicalSize.width / 2, 20));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 5000)));
    await settle(tester);
  }

  /// The four texts of each card.
  List<Rect> cardTextRects(WidgetTester tester) {
    final texts = find.descendant(of: cards, matching: find.byType(RichText));
    return [
      for (final element in texts.evaluate())
        if (!const {'₿', 'Ξ', 'Ł'}.contains(
          (element.renderObject! as RenderParagraph).text.toPlainText(),
        ))
          tester.getRect(find.byElementPredicate((e) => e == element)),
    ];
  }

  /// Fails if [a] and [b] share more than an edge.
  void expectApart(Rect a, Rect b, String reason) {
    final shared = a.intersect(b);
    expect(
      shared.width > 0.01 && shared.height > 0.01,
      isFalse,
      reason: '$reason: $a over $b',
    );
  }

  void expectInWindow(WidgetTester tester, Rect rect, String what) {
    final window = (Offset.zero & tester.view.physicalSize).inflate(0.01);
    expect(
      window.expandToInclude(rect),
      window,
      reason: '$what leaves the window: $rect',
    );
  }

  /// Fails unless every text in [within] is drawn whole.
  void expectWholeTexts(WidgetTester tester, Finder within) {
    final texts = find.descendant(of: within, matching: find.byType(RichText));
    expect(texts, findsWidgets);
    for (final element in texts.evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final shown = paragraph.text.toPlainText();
      expect(paragraph.didExceedMaxLines, isFalse, reason: '"$shown" is cut');
      expect(
        paragraph.getMaxIntrinsicHeight(paragraph.size.width),
        lessThanOrEqualTo(paragraph.size.height + 0.5),
        reason: '"$shown" gets less height than it needs',
      );
      expect(
        paragraph.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: '"$shown" gets less width than its longest word',
      );
    }
  }

  /// The bar floats at the foot of the window with the currency, the time of
  /// the prices and Refresh on it, all usable.
  void expectBar(WidgetTester tester, {bool priced = true}) {
    expect(tester.takeException(), isNull);
    expect(bar, findsOneWidget);
    final glass = barRect(tester);
    final window = tester.view.physicalSize;
    expectInWindow(tester, glass, 'the bar');
    expect(window.height - glass.bottom, inExclusiveRange(0, 48));
    expect(glass.left, greaterThan(0));
    expect(glass.right, lessThan(window.width));
    final parts = [picker, if (priced) label, refresh];
    for (final part in parts) {
      expect(find.descendant(of: bar, matching: part), findsOneWidget);
      final rect = tester.getRect(part);
      expect(
        glass.inflate(0.01).expandToInclude(rect),
        glass.inflate(0.01),
        reason: '$part is not on the bar',
      );
    }
    // Side by side, or the time on a row of its own at large text.
    for (var i = 0; i < parts.length; i++) {
      for (var j = i + 1; j < parts.length; j++) {
        expectApart(
          tester.getRect(parts[i]),
          tester.getRect(parts[j]),
          'two parts of the bar overlap',
        );
      }
    }
    expect(picker.hitTestable(), findsOneWidget);
    expect(refresh.hitTestable(), findsOneWidget);
    expectWholeTexts(tester, bar);
  }

  group('F13 bottom bar', () {
    testWidgets('replaces the app bar and the Coin Ticker line', (
      tester,
    ) async {
      await openApp(tester);

      expect(find.byType(AppBar), findsNothing);
      expect(find.textContaining('Coin Ticker'), findsNothing);
      api = Api.offline;
      await tapRefresh(tester);
      expect(find.textContaining('Coin Ticker'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    }, variant: windows);

    for (final scale in const [1.0, 1.25, 1.5]) {
      testWidgets('stays at the foot with currency, time and Refresh whole on '
          'it at every window width, at text size $scale', (tester) async {
        await openApp(tester, size: const Size(350, 470), textScale: scale);

        for (final warning in [false, true]) {
          if (warning) {
            api = Api.offline;
            await tapRefresh(tester);
            expect(notice, findsOneWidget);
          }
          for (var width = 350.0; width <= 1920; width += 10) {
            tester.view.physicalSize = Size(width, 470);
            await tester.pump();
            expectBar(tester);
          }
          tester.view.physicalSize = const Size(350, 470);
          await settle(tester);
        }
      }, variant: windows);
    }

    testWidgets('shows the currency and Refresh, and no time, when there are '
        'no prices', (tester) async {
      api = Api.offline;
      await openApp(tester, size: const Size(350, 470));

      expectBar(tester, priced: false);
      expect(label, findsNothing);
    }, variant: windows);

    testWidgets('covers no card at the minimum size, without any scrolling', (
      tester,
    ) async {
      await openApp(tester, size: const Size(350, 470));

      for (var i = 0; i < 3; i++) {
        final card = tester.getRect(cards.at(i));
        expectInWindow(tester, card, 'card $i');
        expectApart(card, barRect(tester), 'the bar covers card $i');
      }
    }, variant: windows);

    testWidgets('does not move when the cards are scrolled', (tester) async {
      await openApp(tester, size: const Size(350, 470), textScale: 2);
      final before = barRect(tester);
      final firstCard = tester.getRect(cards.first);

      await scrollToEnd(tester);

      expect(tester.getRect(cards.first).top, lessThan(firstCard.top));
      expect(barRect(tester), before);
      expectBar(tester);
    }, variant: windows);
  });

  group('F3 progress on the bottom bar', () {
    testWidgets('runs on the bar with Refresh disabled during every load', (
      tester,
    ) async {
      Future<void> expectLoading() async {
        expect(progress, findsOneWidget);
        expect(find.descendant(of: bar, matching: progress), findsOneWidget);
        final glass = barRect(tester).inflate(0.01);
        final line = tester.getRect(progress);
        expect(glass.expandToInclude(line), glass, reason: 'off the bar');
        expect(line.width, greaterThan(glass.width / 2));
        final button = find.widgetWithIcon(IconButton, Icons.refresh);
        expect(tester.widget<IconButton>(button).onPressed, isNull);
        final sent = requests;
        await tester.tap(refresh, warnIfMissed: false);
        await settle(tester);
        expect(requests, sent, reason: 'Refresh was not disabled');
      }

      Future<void> release() async {
        gate!.complete();
        gate = null;
        await settle(tester);
        expect(progress, findsNothing);
        final button = find.widgetWithIcon(IconButton, Icons.refresh);
        expect(tester.widget<IconButton>(button).onPressed, isNotNull);
      }

      gate = Completer<void>();
      await openApp(tester);
      await expectLoading();
      await release();

      gate = Completer<void>();
      api = Api.offline;
      await tapRefresh(tester);
      await expectLoading();
      await release();

      gate = Completer<void>();
      api = Api.ok;
      await tester.tap(retry);
      await settle(tester);
      await expectLoading();
      await release();
    }, variant: windows);
  });

  group('F13 warning sign beside the time (F12)', () {
    const triangles = [
      Icons.warning,
      Icons.warning_rounded,
      Icons.warning_outlined,
      Icons.warning_sharp,
      Icons.warning_amber,
      Icons.warning_amber_rounded,
      Icons.warning_amber_outlined,
      Icons.warning_amber_sharp,
    ];

    /// The icons of the bar other than the ones of its two buttons.
    Set<IconData> signs(WidgetTester tester) {
      final ofButtons = find
          .descendant(
            of: find.byWidgetPredicate(
              (w) => w is IconButton || w is TextButton,
            ),
            matching: find.byType(Icon),
          )
          .evaluate()
          .toSet();
      return {
        for (final element
            in find.descendant(of: bar, matching: find.byType(Icon)).evaluate())
          if (!ofButtons.contains(element)) (element.widget as Icon).icon!,
      };
    }

    for (final size in const [Size(1280, 720), Size(350, 470)]) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets(
        'is a triangle after a failed load and another shape when the '
        'prices are fresh, at $at',
        (tester) async {
          await openApp(tester, size: size);
          final normal = signs(tester);
          expect(normal, hasLength(1));
          expect(triangles, isNot(contains(normal.single)));

          api = Api.offline;
          await tapRefresh(tester);
          final warning = signs(tester);
          expect(warning, hasLength(1));
          expect(triangles, contains(warning.single));

          api = Api.ok;
          await tester.tap(retry);
          await settle(tester);
          expect(signs(tester), normal);
        },
        variant: windows,
      );
    }

    testWidgets('shows after a silent auto refresh fails, with no notice', (
      tester,
    ) async {
      await openApp(tester);
      api = Api.offline;

      await tester.pump(const Duration(seconds: 60));
      await settle(tester);

      expect(notice, findsNothing);
      expect(triangles, containsAll(signs(tester)));
      expect(signs(tester), hasLength(1));
    }, variant: windows);
  });

  group('F13 error notice', () {
    for (final entry in messages.entries) {
      testWidgets('says "${entry.value}" with Retry just above the bar, and '
          'Retry loads again', (tester) async {
        api = entry.key;
        await openApp(tester, size: const Size(350, 470));
        if (entry.key == Api.silent) {
          await tester.pump(const Duration(seconds: 31));
          await settle(tester);
        }

        expect(notice, findsOneWidget);
        expect(
          find.descendant(of: notice, matching: find.text(entry.value)),
          findsOneWidget,
        );
        expect(retry.hitTestable(), findsOneWidget);
        expect(find.descendant(of: notice, matching: retry), findsOneWidget);
        expectWholeTexts(tester, notice);
        final gap = barRect(tester).top - noticeRect(tester).bottom;
        expect(gap, inInclusiveRange(0, 24));
        for (final text in cardTextRects(tester)) {
          expectApart(text, noticeRect(tester), 'the notice covers a card');
          expectApart(text, barRect(tester), 'the bar covers a card');
        }

        api = Api.ok;
        await tester.tap(retry);
        await settle(tester);
        expect(notice, findsNothing);
        expect(priceCard('ETH', '1,466.00', 'USD'), findsOneWidget);
      }, variant: windows);
    }

    for (final size in const [
      Size(350, 470),
      Size(350, 900),
      Size(539, 470),
      Size(540, 470),
      Size(700, 470),
      Size(1159, 470),
      Size(1160, 470),
      Size(1280, 720),
      Size(1920, 1080),
    ]) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('covers no price and not the bar at $at', (tester) async {
        await openApp(tester, size: size);
        // The longest of the messages.
        api = Api.rateLimit;
        await tapRefresh(tester);

        expect(tester.takeException(), isNull);
        final glass = noticeRect(tester);
        expectInWindow(tester, glass, 'the notice');
        expectApart(glass, barRect(tester), 'the notice covers the bar');
        expect(
          barRect(tester).top - glass.bottom,
          inInclusiveRange(0, 24),
          reason: 'not just above the bar',
        );
        final texts = cardTextRects(tester);
        expect(texts, hasLength(12));
        for (final text in texts) {
          expectInWindow(tester, text, 'a card text');
          expectApart(text, glass, 'the notice covers a card');
          expectApart(text, barRect(tester), 'the bar covers a card');
        }
        expectBar(tester);
      }, variant: windows);
    }

    testWidgets('follows the window when it is resized while it shows', (
      tester,
    ) async {
      await openApp(tester);
      api = Api.rateLimit;
      await tapRefresh(tester);

      for (final size in const [
        Size(350, 470),
        Size(800, 600),
        Size(1920, 1080),
        Size(350, 470),
      ]) {
        tester.view.physicalSize = size;
        await settle(tester);
        expect(tester.takeException(), isNull);
        expectApart(noticeRect(tester), barRect(tester), 'over the bar');
        for (final text in cardTextRects(tester)) {
          expectApart(text, noticeRect(tester), 'over a card at $size');
        }
      }
    }, variant: windows);
  });

  group('F13 layout: scrolling under the bar', () {
    for (final (size, scale) in const [
      (Size(350, 470), 1.5),
      (Size(350, 470), 2.0),
      (Size(700, 470), 2.0),
      (Size(1920, 470), 2.0),
      (Size(350, 300), 1.0),
      (Size(1280, 250), 1.0),
    ]) {
      for (final failed in [false, true]) {
        testWidgets('leaves no card under the bar'
            '${failed ? ' or the notice' : ''} at the end of the scroll, at '
            '${size.width.toInt()}x${size.height.toInt()} and text size '
            '$scale', (tester) async {
          await openApp(tester, size: size, textScale: scale);
          if (failed) {
            api = Api.offline;
            await tapRefresh(tester);
          }

          await scrollToEnd(tester);

          expect(tester.takeException(), isNull);
          final top = failed ? noticeRect(tester).top : barRect(tester).top;
          // Only a window too short for the notice itself may be left out.
          expect(top, greaterThan(0));
          for (var i = 0; i < 3; i++) {
            expect(
              tester.getRect(cards.at(i)).bottom,
              lessThanOrEqualTo(top + 0.01),
              reason: 'card $i',
            );
          }
        }, variant: windows);
      }
    }

    // From the review of B41: at large text the currency line of a card in
    // three columns touched the edge of the card.
    for (final (size, scale) in const [
      (Size(1160, 470), 1.0),
      (Size(1397, 470), 1.25),
      (Size(1920, 470), 1.5),
    ]) {
      testWidgets('keeps the currency clear of the card edge and the bar in '
          'three columns at ${size.width.toInt()}x470, text size $scale', (
        tester,
      ) async {
        await openApp(tester, size: size, textScale: scale);
        expect(
          tester.getRect(cards.at(0)).top,
          tester.getRect(cards.at(2)).top,
          reason: 'not in columns',
        );
        await scrollToEnd(tester);

        for (var i = 0; i < 3; i++) {
          final currency = tester.getRect(
            find.descendant(of: cards.at(i), matching: find.text('USD')),
          );
          expect(
            tester.getRect(cards.at(i)).bottom - currency.bottom,
            greaterThanOrEqualTo(4),
          );
          expectApart(currency, barRect(tester), 'the bar covers the currency');
        }
      }, variant: windows);
    }
  });

  group('F13 glass', () {
    void expectGlass(WidgetTester tester, Finder content) {
      final filterFinder = glassOf(content);
      expect(filterFinder, findsOneWidget);
      final filter = tester.widget<BackdropFilter>(filterFinder);
      expect('${filter.filter}', contains('blur'), reason: 'not frosted');

      // The blur stops at the panel.
      final clip = find.ancestor(
        of: filterFinder,
        matching: find.byWidgetPredicate(
          (w) => w is ClipRRect || w is ClipRect || w is ClipPath,
        ),
      );
      expect(clip, findsWidgets);
      expect(tester.getSize(clip.first), tester.getSize(filterFinder));

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: filterFinder,
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      // See-through: what lies behind shows.
      expect(decoration.color!.a, inExclusiveRange(0, 1));
      // A light edge: lighter than the fill, over the dark page.
      const page = Color(0xFF282A36);
      double light(Color color) =>
          Color.alphaBlend(color, page).computeLuminance();
      final border = decoration.border;
      expect(border, isA<Border>(), reason: 'no edge');
      final edge = (border! as Border).top;
      expect(edge.width, greaterThan(0));
      expect(light(edge.color), greaterThan(light(decoration.color!)));
    }

    testWidgets('is only the bar, and the notice while there is one', (
      tester,
    ) async {
      await openApp(tester);

      expect(find.byType(BackdropFilter), findsOneWidget);
      expectGlass(tester, picker);
      expect(glassOf(cards.first), findsNothing);

      api = Api.offline;
      await tapRefresh(tester);

      expect(find.byType(BackdropFilter), findsNWidgets(2));
      expectGlass(tester, picker);
      expectGlass(tester, retry);
      expect(glassOf(cards.first), findsNothing);
    }, variant: windows);

    testWidgets('keeps every text on it readable over the lightest colour '
        'behind', (tester) async {
      double contrast(Color a, Color b) {
        final la = a.computeLuminance();
        final lb = b.computeLuminance();
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
      }

      Set<String> expectReadable(Finder content) {
        final glass = glassOf(content);
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find
                          .descendant(
                            of: glass,
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        final lightest = Color.alphaBlend(decoration.color!, foreground);

        /// [lightest] with the fills of the buttons between the glass and the
        /// text at [element] laid over it.
        Color behind(Element element) {
          final fills = <Color>[];
          element.visitAncestorElements((ancestor) {
            final widget = ancestor.widget;
            if (widget is Material && widget.color != null) {
              fills.add(widget.color!);
            }
            if (widget case DecoratedBox(
              decoration: BoxDecoration(:final color?),
            ) when color != decoration.color) {
              fills.add(color);
            }
            return widget is! BackdropFilter;
          });
          return fills.reversed.fold(
            lightest,
            (under, fill) => Color.alphaBlend(fill, under),
          );
        }

        final checked = <String>{};
        final texts = find.descendant(
          of: glass,
          matching: find.byType(RichText),
        );
        for (final element in texts.evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          final style = paragraph.text.style!;
          if (style.fontFamily == 'MaterialIcons') continue;
          final shown = paragraph.text.toPlainText();
          final background = behind(element);
          expect(
            contrast(Color.alphaBlend(style.color!, background), background),
            greaterThanOrEqualTo(4.5),
            reason: '"$shown" ${style.color} on $background',
          );
          checked.add(shown.replaceAll('\n', ' '));
        }
        return checked;
      }

      await openApp(tester);
      final time = contains(startsWith('Prices from'));
      expect(expectReadable(picker), allOf(contains('USD'), time));

      api = Api.rateLimit;
      await tapRefresh(tester);

      expect(expectReadable(picker), allOf(contains('USD'), time));
      expect(expectReadable(retry), {messages[Api.rateLimit], 'Retry'});
    }, variant: windows);
  });
}
