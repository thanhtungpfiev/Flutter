import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/price_card.dart';
import '../../../../helpers/segoe_ui.dart';

class MockCoinRatesCubit extends MockCubit<CoinRatesState>
    implements CoinRatesCubit {}

/// Where the strokes of each coin symbol are, as parts of the font size from
/// the left and top of its text box: Segoe UI Bold, line height 1. The box is
/// not the strokes: those of the bitcoin sign end below it.
const _symbolInk = {
  '₿': Rect.fromLTRB(0.061, 0.125, 0.547, 1.016),
  'Ξ': Rect.fromLTRB(0.029, 0.214, 0.524, 0.914),
  'Ł': Rect.fromLTRB(0.001, 0.214, 0.497, 0.914),
};

/// The strokes of [symbol] on screen; [text] finds the text that draws it.
Rect _inkOf(WidgetTester tester, Finder text, String symbol) {
  final box = tester.getRect(text);
  // The line height is 1, so the box is as high as the font is large.
  final size = box.height;
  final ink = _symbolInk[symbol]!;
  return Rect.fromLTRB(
    box.left + ink.left * size,
    box.top + ink.top * size,
    box.left + ink.right * size,
    box.top + ink.bottom * size,
  );
}

/// The picture of the screen as raw RGBA, one pixel for each logical one: the
/// view must have a device pixel ratio of 1. It shows what is painted, with
/// what Material mixes into a colour while painting.
Future<ByteData> _screenPixels(WidgetTester tester) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  late ByteData pixels;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  return pixels;
}

void main() {
  late MockCoinRatesCubit cubit;

  // The screen gets a fixed zone, so the label holds on any machine.
  final loadedAt = DateTime.utc(2026, 12, 24, 7, 5, 32);
  Duration gmtPlus7(DateTime _) => const Duration(hours: 7);
  const label = 'Prices from 24 Dec, 14:05:32 GMT+7';
  // Matches the label on one line as well as on two.
  final anyLabel = find.textContaining('Prices from');
  final eurRates = CoinRatesSnapshot(
    rates: const [
      CoinRate(crypto: 'BTC', currency: 'EUR', rate: 40000),
      CoinRate(crypto: 'ETH', currency: 'EUR', rate: 1200),
      CoinRate(crypto: 'LTC', currency: 'EUR', rate: 35),
    ],
    loadedAt: loadedAt,
  );

  setUp(() {
    cubit = MockCoinRatesCubit();
    when(() => cubit.fetchRates(any())).thenAnswer((_) async {});
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    CoinRatesState state, {
    ThemeData? theme,
    PriceScreen? screen,
  }) {
    when(() => cubit.state).thenReturn(state);
    return tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: BlocProvider<CoinRatesCubit>.value(
          value: cubit,
          child: screen ?? PriceScreen(gmtOffsetAt: gmtPlus7),
        ),
      ),
    );
  }

  testWidgets('shows each rate as a formatted price', (tester) async {
    await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

    expect(priceCard('BTC', '40,000.00', 'EUR'), findsOneWidget);
    expect(priceCard('LTC', '35.00', 'EUR'), findsOneWidget);
  });

  testWidgets('shows a placeholder until rates are loaded', (tester) async {
    await pumpScreen(tester, const CoinRatesLoading('EUR'));

    expect(priceCard('BTC', '?', 'EUR'), findsOneWidget);
  });

  testWidgets('shows a progress bar while loading', (tester) async {
    await pumpScreen(tester, const CoinRatesLoading('EUR'));

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('hides the progress bar once rates are loaded', (tester) async {
    await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('refetches the selected currency from the Refresh button', (
    tester,
  ) async {
    await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

    await tester.tap(find.byTooltip('Refresh'));

    verify(() => cubit.fetchRates('EUR')).called(1);
  });

  testWidgets('disables the Refresh button while loading', (tester) async {
    await pumpScreen(tester, const CoinRatesLoading('EUR'));

    await tester.tap(find.byTooltip('Refresh'));

    verifyNever(() => cubit.fetchRates(any()));
  });

  group('F12 price time', () {
    Color colourOf(WidgetTester tester, Finder text) =>
        tester.renderObject<RenderParagraph>(text).text.style!.color!;

    for (final (colour, moment, state) in [
      ('normal', 'once loaded', CoinRatesLoaded('EUR', eurRates)),
      (
        'normal',
        'while reloading fresh prices',
        CoinRatesLoading('EUR', snapshot: eurRates, hasFreshPrices: true),
      ),
      (
        'warning',
        'while loading saved prices',
        CoinRatesLoading('EUR', snapshot: eurRates),
      ),
      (
        'warning',
        'after a failed load',
        CoinRatesError('EUR', 'No internet connection', snapshot: eurRates),
      ),
      (
        'warning',
        'after a failed auto refresh',
        CoinRatesError(
          'EUR',
          'No internet connection',
          snapshot: eurRates,
          isSilent: true,
        ),
      ),
    ]) {
      testWidgets('shows the load time in the $colour colour $moment', (
        tester,
      ) async {
        await pumpScreen(tester, state);

        expect(priceCard('BTC', '40,000.00', 'EUR'), findsOneWidget);
        expect(find.text(label), findsOneWidget);
        final appName = colourOf(tester, find.text('🤑 Coin Ticker'));
        final shown = colourOf(tester, find.text(label));
        if (colour == 'normal') {
          expect(shown, appName);
        } else {
          expect(shown, isNot(appName));
          expect(shown, const Color(0xFFFFB86C));
        }
      });
    }

    for (final (name, state) in const [
      ('while loading', CoinRatesLoading('EUR')),
      ('after a failed load', CoinRatesError('EUR', 'No internet connection')),
    ]) {
      testWidgets('shows placeholders and no time when there are no prices '
          '$name', (tester) async {
        await pumpScreen(tester, state);

        expect(priceCard('BTC', '?', 'EUR'), findsOneWidget);
        expect(anyLabel, findsNothing);
      });
    }

    testWidgets('changes the time with the new load even when no price '
        'changed', (tester) async {
      final states = StreamController<CoinRatesState>();
      addTearDown(states.close);
      whenListen(
        cubit,
        states.stream,
        initialState: CoinRatesLoaded('EUR', eurRates),
      );
      await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));
      expect(find.text(label), findsOneWidget);

      states.add(
        CoinRatesLoading('EUR', snapshot: eurRates, hasFreshPrices: true),
      );
      await tester.pump();
      expect(find.text(label), findsOneWidget);

      states.add(
        CoinRatesLoaded(
          'EUR',
          CoinRatesSnapshot(
            rates: eurRates.rates,
            loadedAt: loadedAt.add(const Duration(seconds: 60)),
          ),
        ),
      );
      await tester.pump();

      expect(priceCard('BTC', '40,000.00', 'EUR'), findsOneWidget);
      expect(find.text('Prices from 24 Dec, 14:06:32 GMT+7'), findsOneWidget);
      expect(find.text(label), findsNothing);
    });

    testWidgets('writes the time zone that applied when the prices were '
        'loaded, not the one that applies now', (tester) async {
      // The clocks went back an hour between the load and now.
      final change = DateTime.utc(2025, 10, 26, 1);
      final snapshot = CoinRatesSnapshot(
        rates: eurRates.rates,
        loadedAt: DateTime.utc(2025, 10, 25, 7, 5, 32),
      );

      await pumpScreen(
        tester,
        CoinRatesLoaded('EUR', snapshot),
        screen: PriceScreen(
          gmtOffsetAt: (time) => Duration(hours: time.isBefore(change) ? 2 : 1),
        ),
      );

      expect(find.text('Prices from 25 Oct, 09:05:32 GMT+2'), findsOneWidget);
    });

    // These two tell the seasons apart only on a machine whose time zone has
    // daylight saving time.
    for (final (season, month) in [('winter', 1), ('summer', 7)]) {
      testWidgets("uses the machine's time zone unless told otherwise, in "
          '$season', (tester) async {
        final local = DateTime(2026, month, 15, 14, 5, 32);
        final offset = local.timeZoneOffset;
        final minutes = offset.inMinutes.abs();
        final zone =
            'GMT${offset.isNegative ? '-' : '+'}${minutes ~/ 60}'
            '${minutes % 60 == 0 ? '' : ':${'${minutes % 60}'.padLeft(2, '0')}'}';
        final snapshot = CoinRatesSnapshot(
          rates: eurRates.rates,
          loadedAt: local.toUtc(),
        );

        await pumpScreen(
          tester,
          CoinRatesLoaded('EUR', snapshot),
          screen: const PriceScreen(),
        );

        final day = month == 1 ? '15 Jan' : '15 Jul';
        expect(find.text('Prices from $day, 14:05:32 $zone'), findsOneWidget);
      });
    }
  });

  group('F9 currency picker', () {
    final currencyPicker = find.byType(DropdownButton<String>);

    testWidgets(
      'greys out the picker and keeps showing the currency being loaded',
      (tester) async {
        await pumpScreen(tester, const CoinRatesLoading('EUR'));

        final shownCurrency = find.descendant(
          of: currencyPicker,
          matching: find.text('EUR'),
        );
        expect(shownCurrency, findsOneWidget);
        final context = tester.element(shownCurrency);
        expect(
          DefaultTextStyle.of(context).style.color,
          Theme.of(context).disabledColor,
        );
      },
    );

    testWidgets('does not open the currency list while loading', (
      tester,
    ) async {
      await pumpScreen(tester, const CoinRatesLoading('EUR'));

      await tester.tap(currencyPicker);
      // The progress bar never settles, so wait out the menu animation.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('GBP'), findsNothing);
      verifyNever(() => cubit.fetchRates(any()));
    });

    for (final (outcome, finalState) in [
      ('rates load', CoinRatesLoaded('EUR', eurRates)),
      ('loading fails', const CoinRatesError('EUR', 'No internet connection')),
    ]) {
      testWidgets('lets the user pick a currency again after $outcome', (
        tester,
      ) async {
        whenListen(
          cubit,
          Stream.value(finalState),
          initialState: const CoinRatesLoading('EUR'),
        );
        await pumpScreen(tester, const CoinRatesLoading('EUR'));
        await tester.pump(); // deliver the final state

        await tester.tap(currencyPicker);
        await tester.pumpAndSettle();
        await tester.tap(find.text('GBP').last);
        await tester.pumpAndSettle();

        verify(() => cubit.fetchRates('GBP')).called(1);
      });
    }
  });

  group('window size', () {
    void resizeWindow(WidgetTester tester, double width, double height) {
      tester.view
        ..physicalSize = Size(width, height)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    final currencyPicker = find.byType(DropdownButton<String>);

    for (final (width, height) in [
      (500.0, 400.0),
      (300.0, 300.0),
      (300.0, 200.0),
    ]) {
      testWidgets(
        '${width.toInt()}x${height.toInt()}: no overflow, picker reachable',
        (tester) async {
          resizeWindow(tester, width, height);

          // A RenderFlex overflow is reported as a test failure by itself.
          await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));
          await tester.scrollUntilVisible(currencyPicker, 50);
          await tester.pumpAndSettle();

          expect(currencyPicker.hitTestable(), findsOneWidget);
        },
      );
    }

    testWidgets('1280x720: keeps the picker pinned to the bottom', (
      tester,
    ) async {
      resizeWindow(tester, 1280, 720);

      await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

      final pickerBar = find.ancestor(
        of: currencyPicker,
        matching: find.byType(Container),
      );
      expect(tester.getBottomLeft(pickerBar.first).dy, 720);
    });

    group('F11 minimum window size', () {
      // The runner stops the window here, so this is the smallest layout a
      // user can see. Read from the runner so the two cannot drift apart.
      late double minWidth;
      late double minHeight;
      final windows = TargetPlatformVariant.only(TargetPlatform.windows);

      // Price lengths depend on real glyph widths: the default test font
      // draws every character 1 em wide, about twice as wide as Segoe UI.
      setUpAll(() async {
        minWidth = _readRunnerConstant('kMinClientWidth').toDouble();
        minHeight = _readRunnerConstant('kMinClientHeight').toDouble();
        await loadSegoeUi();
        // The emoji of the app name comes from its own font, and is less than
        // half as wide without it.
        final path = '${Platform.environment['WINDIR']}\\Fonts\\seguiemj.ttf';
        final file = File(path);
        if (!file.existsSync()) {
          fail('Segoe UI Emoji not found at $path; F11 tests measure with it.');
        }
        await (FontLoader('Segoe UI Emoji')..addFont(
              Future.value(ByteData.sublistView(file.readAsBytesSync())),
            ))
            .load();
      });

      // One more digit than any of today's prices; RUB has decimals, so it
      // is longer than IDR.
      // The widest label: May, two-digit day, and with [longestZone] the
      // longest time zone there is; together it reads 28 May, 23:59:59.
      final longestRates = CoinRatesSnapshot(
        rates: const [
          CoinRate(crypto: 'BTC', currency: 'RUB', rate: 99999999.99),
          CoinRate(crypto: 'ETH', currency: 'RUB', rate: 1234567.89),
          CoinRate(crypto: 'LTC', currency: 'RUB', rate: 45678.9),
        ],
        loadedAt: DateTime.utc(2026, 5, 28, 11, 14, 59),
      );
      const longestLabel = 'Prices from 28 May, 23:59:59 GMT+12:45';
      Duration longestZone(DateTime _) =>
          const Duration(hours: 12, minutes: 45);
      final longestPrice = formatPrice(99999999.99, 'RUB');

      Future<void> pumpAtMinimumSize(WidgetTester tester) {
        resizeWindow(tester, minWidth, minHeight);
        // A RenderFlex overflow is reported as a test failure by itself.
        return pumpScreen(tester, CoinRatesLoaded('RUB', longestRates));
      }

      testWidgets(
        'fits every price card and the currency picker without scrolling '
        'at the minimum window size',
        (tester) async {
          await pumpAtMinimumSize(tester);

          for (final scrollable in tester.stateList<ScrollableState>(
            find.byType(Scrollable),
          )) {
            expect(scrollable.position.maxScrollExtent, 0);
          }
          final cards = find.byType(CryptoCard);
          expect(cards, findsNWidgets(3));
          final window = Offset.zero & Size(minWidth, minHeight);
          for (final widget in [
            for (var i = 0; i < 3; i++) cards.at(i),
            currencyPicker,
          ]) {
            final rect = tester.getRect(widget);
            expect(window.intersect(rect), rect);
          }
          expect(currencyPicker.hitTestable(), findsOneWidget);
        },
        variant: windows,
      );

      Future<void> pumpBar(WidgetTester tester, double width) {
        resizeWindow(tester, width, minHeight);
        // A RenderFlex overflow is reported as a test failure by itself.
        return pumpScreen(
          tester,
          CoinRatesError(
            'RUB',
            'No internet connection',
            snapshot: longestRates,
          ),
          // Inside the test, so the theme follows the Windows platform.
          theme: ThemeData(fontFamilyFallback: ['Segoe UI Emoji']),
          screen: PriceScreen(gmtOffsetAt: longestZone),
        );
      }

      void expectUncut(WidgetTester tester, Finder text) {
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(
          paragraph.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(paragraph.size.width),
        );
        expect(
          paragraph.size.height,
          paragraph.getMinIntrinsicHeight(double.infinity),
        );
      }

      /// The whole label, on the toolbar, left of a Refresh button that is
      /// inside the window.
      void expectWholeLabelAndRefresh(WidgetTester tester, double width) {
        expect(
          tester.widget<Text>(anyLabel).data!.replaceAll('\n', ' '),
          longestLabel,
        );
        expectUncut(tester, anyLabel);
        expect(tester.widget<Text>(anyLabel).textAlign, TextAlign.end);
        final labelRect = tester.getRect(anyLabel);
        expect(labelRect.top, greaterThanOrEqualTo(0));
        expect(labelRect.bottom, lessThanOrEqualTo(kToolbarHeight));
        final button = tester.getRect(find.byType(IconButton));
        expect(labelRect.right, lessThanOrEqualTo(button.left));
        expect(button.right, lessThanOrEqualTo(width));
      }

      // `null` is the minimum window width, known only once the tests run.
      for (final (name, fixedWidth, lines) in [
        ('the minimum window size', null, 2),
        ('419 px wide', 419.0, 2),
        ('420 px wide', 420.0, 1),
      ]) {
        testWidgets(
          'fits the app name, the label and Refresh on the app bar at $name',
          (tester) async {
            final width = fixedWidth ?? minWidth;

            await pumpBar(tester, width);

            expectWholeLabelAndRefresh(tester, width);
            final paragraph = tester.renderObject<RenderParagraph>(anyLabel);
            final painter = TextPainter(
              text: paragraph.text,
              textDirection: TextDirection.ltr,
              textScaler: paragraph.textScaler,
            )..layout(maxWidth: paragraph.size.width);
            expect(painter.computeLineMetrics(), hasLength(lines));
            painter.dispose();
            final title = find.text('🤑 Coin Ticker');
            expectUncut(tester, title);
            expect(
              tester.getRect(title).right,
              lessThan(tester.getRect(anyLabel).left),
            );
            for (final scrollable in tester.stateList<ScrollableState>(
              find.byType(Scrollable),
            )) {
              expect(scrollable.position.maxScrollExtent, 0);
            }
            final window = Offset.zero & Size(width, minHeight);
            final picker = tester.getRect(currencyPicker);
            expect(window.intersect(picker), picker);
          },
          variant: windows,
        );
      }

      for (final (name, fixedWidth) in [
        ('the minimum window size', null),
        ('420 px wide', 420.0),
      ]) {
        testWidgets(
          'keeps the whole label and Refresh in the window at the largest '
          'Windows text size, at $name',
          (tester) async {
            final width = fixedWidth ?? minWidth;
            tester.platformDispatcher.textScaleFactorTestValue = 2.25;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await pumpBar(tester, width);

            expectWholeLabelAndRefresh(tester, width);
          },
          variant: windows,
        );
      }

      testWidgets(
        'keeps the longest price on one line at the minimum window size',
        (tester) async {
          await pumpAtMinimumSize(tester);

          final price = find.text(longestPrice);
          final paragraph = tester.renderObject<RenderParagraph>(price);
          // Not scaled down to fit either.
          expect(
            tester.getRect(price).width,
            moreOrLessEquals(paragraph.size.width, epsilon: 0.01),
          );
          // Laid out without a width limit, the text is one line by
          // definition; it must fit the card and be that tall.
          expect(
            paragraph.getMaxIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(paragraph.size.width),
          );
          expect(
            paragraph.size.height,
            paragraph.getMinIntrinsicHeight(double.infinity),
          );
        },
        variant: windows,
      );

      testWidgets(
        'opens the currency picker and selects a currency at the minimum '
        'window size',
        (tester) async {
          await pumpAtMinimumSize(tester);

          await tester.tap(currencyPicker);
          await tester.pumpAndSettle();
          // The menu puts RUB over the button, so the currency just below it
          // is cut off by the window edge; the one just above is not.
          await tester.tap(find.text('RON').last);
          await tester.pumpAndSettle();

          verify(() => cubit.fetchRates('RON')).called(1);
        },
        variant: windows,
      );
    });
  });

  testWidgets('offers Retry on the error SnackBar', (tester) async {
    whenListen(
      cubit,
      Stream.value(const CoinRatesError('EUR', 'No internet connection')),
      initialState: const CoinRatesLoading('EUR'),
    );
    await pumpScreen(tester, const CoinRatesLoading('EUR'));
    await tester.pump(); // deliver the error state
    await tester.pump(const Duration(seconds: 1)); // SnackBar slides in

    expect(find.text('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Retry'));

    verify(() => cubit.fetchRates('EUR')).called(1);
  });

  group('F8 auto refresh', () {
    testWidgets('shows no SnackBar for a failed auto refresh, only the prices '
        'and their time', (tester) async {
      whenListen(
        cubit,
        Stream.value(
          CoinRatesError(
            'EUR',
            'No internet connection',
            snapshot: eurRates,
            isSilent: true,
          ),
        ),
        initialState: CoinRatesLoading('EUR', snapshot: eurRates),
      );
      await pumpScreen(tester, CoinRatesLoading('EUR', snapshot: eurRates));
      await tester.pump(); // deliver the error state
      await tester.pump(const Duration(seconds: 1)); // time to slide in

      expect(find.byType(SnackBar), findsNothing);
      expect(priceCard('BTC', '40,000.00', 'EUR'), findsOneWidget);
      expect(find.text(label), findsOneWidget);
    });

    testWidgets('counts the 60 seconds again when the currency list opens', (
      tester,
    ) async {
      await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

      await tester.tap(find.byType(DropdownButton<String>));
      await tester.pumpAndSettle();

      verify(() => cubit.restartAutoRefresh()).called(1);
      verifyNever(() => cubit.fetchRates(any()));
    });
  });

  group('F13 colours', () {
    // Written here, not read from the app: the palette of the requirement and
    // the one mix of it, the foreground at 80% on the card.
    const allowed = [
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
      Color(0xFFCECFCC),
    ];
    const currentLine = Color(0xFF44475A);
    const green = Color(0xFF50FA7B);
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);
    final picker = find.byType(DropdownButton<String>);

    // Where the symbol lies next to the texts depends on real glyph widths.
    setUpAll(loadSegoeUi);

    final states = <String, CoinRatesState>{
      'while loading': const CoinRatesLoading('EUR'),
      'with prices': CoinRatesLoaded('EUR', eurRates),
      'after a failed load': CoinRatesError(
        'EUR',
        'No internet connection',
        snapshot: eurRates,
      ),
    };

    /// The real app, so the colours come from its own theme.
    Future<void> pumpApp(
      WidgetTester tester,
      CoinRatesState state, {
      double width = 800,
      double height = 600,
    }) async {
      tester.view
        ..physicalSize = Size(width, height)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      sl.registerFactory<CoinRatesCubit>(() => cubit);
      addTearDown(sl.reset);
      // An error arrives after a load, which is when the SnackBar shows.
      final initial = state is CoinRatesError
          ? const CoinRatesLoading('EUR')
          : state;
      when(() => cubit.state).thenReturn(initial);
      whenListen(cubit, Stream.value(state), initialState: initial);
      await tester.pumpWidget(const MyApp(startCurrency: 'EUR'));
      await tester.pump(); // deliver the state
      // The progress bar never settles.
      await tester.pump(const Duration(seconds: 1));
    }

    Future<TestGesture> hover(WidgetTester tester, Finder target) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return mouse;
    }

    Future<void> openList(WidgetTester tester) async {
      await tester.tap(picker);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    /// The open currency list, which paints its own background.
    Finder menuSurface() => find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          '${widget.painter.runtimeType}' == '_DropdownMenuPainter',
    );

    /// The surface of the list, painted after its shadows.
    final paintsMenuSurface = paints
      ..something(
        (method, arguments) =>
            method == #drawRRect &&
            (arguments[1] as Paint).color.toARGB32() == currentLine.toARGB32(),
      );

    /// Every colour a widget on screen paints with, fully transparent ones
    /// left out.
    Set<Color> drawnColours(WidgetTester tester) {
      final colours = <Color>{};
      void add(Color? colour) {
        if (colour != null && colour.a > 0) colours.add(colour);
      }

      void addDecoration(Decoration? decoration) {
        if (decoration is BoxDecoration) {
          add(decoration.color);
          if (decoration.border case final Border border) {
            for (final side in [
              border.top,
              border.right,
              border.bottom,
              border.left,
            ]) {
              if (side.style != BorderStyle.none) add(side.color);
            }
          }
        } else if (decoration is ShapeDecoration) {
          add(decoration.color);
        }
      }

      void addSpan(InlineSpan span) {
        add(span.style?.color);
        if (span is TextSpan) {
          span.children?.forEach(addSpan);
        }
      }

      for (final widget in tester.allWidgets) {
        switch (widget) {
          case RichText(:final text):
            addSpan(text);
          case Material(:final color):
            add(color);
          case Container(:final color, :final decoration):
            add(color);
            addDecoration(decoration);
          case DecoratedBox(:final decoration):
            addDecoration(decoration);
          case ColoredBox(:final color):
            add(color);
          default:
        }
      }
      return colours;
    }

    void expectPalette(WidgetTester tester) {
      final opaque = [for (final c in allowed) c.toARGB32() & 0xFFFFFF];
      final outside = [
        for (final colour in drawnColours(tester))
          if (!opaque.contains(colour.toARGB32() & 0xFFFFFF)) colour,
      ];
      expect(outside, isEmpty);
    }

    for (final width in [1280.0, 700.0, 350.0]) {
      for (final MapEntry(key: name, value: state) in states.entries) {
        testWidgets(
          'draws every colour from the Dracula palette, ${width.toInt()} wide '
          '$name',
          (tester) async {
            await pumpApp(tester, state, width: width);

            expectPalette(tester);
            if (state is CoinRatesLoading) {
              expect(
                find.byType(LinearProgressIndicator),
                // The moving part first, then the track around it.
                paints
                  ..rect(color: green)
                  ..rect(color: currentLine),
              );
            }
          },
          variant: windows,
        );
      }

      testWidgets(
        'draws every colour from the Dracula palette, ${width.toInt()} wide '
        'with the currency list open',
        (tester) async {
          await pumpApp(tester, states['with prices']!, width: width);

          await openList(tester);

          expect(find.text('GBP'), findsOneWidget);
          expectPalette(tester);
          expect(menuSurface(), paintsMenuSurface);
        },
        variant: windows,
      );

      testWidgets(
        'draws every colour from the Dracula palette, ${width.toInt()} wide '
        'with the mouse over Refresh',
        (tester) async {
          await pumpApp(tester, states['with prices']!, width: width);

          await hover(tester, find.byTooltip('Refresh'));

          expect(find.text('Refresh'), findsOneWidget);
          expectPalette(tester);
        },
        variant: windows,
      );
    }

    double contrast(Color text, Color background) {
      expect(background.a, 1);
      final a = Color.alphaBlend(text, background).computeLuminance();
      final b = background.computeLuminance();
      return (max(a, b) + 0.05) / (min(a, b) + 0.05);
    }

    Color colourOf(WidgetTester tester, Finder text) =>
        tester.renderObject<RenderParagraph>(text).text.style!.color!;

    /// What is painted behind [target]: the nearest ancestors that fill a
    /// colour, down to the first opaque one.
    Color backgroundOf(WidgetTester tester, Finder target) {
      final layers = <Color>[];
      tester.element(target).visitAncestorElements((ancestor) {
        final colour = switch (ancestor.widget) {
          Material(:final color) => color,
          DecoratedBox(decoration: BoxDecoration(:final color)) => color,
          ColoredBox(:final color) => color,
          _ => null,
        };
        if (colour == null || colour.a == 0) return true;
        layers.add(colour);
        return colour.a < 1;
      });
      return layers.reversed.reduce(
        (below, above) => Color.alphaBlend(above, below),
      );
    }

    void expectReadable(WidgetTester tester, Finder text, {Color? background}) {
      expect(
        contrast(
          colourOf(tester, text),
          background ?? backgroundOf(tester, text),
        ),
        greaterThanOrEqualTo(4.5),
        reason: '$text',
      );
    }

    void expectReadableCards(WidgetTester tester, {required bool inRows}) {
      for (final (name, code, symbol, price) in const [
        ('Bitcoin', 'BTC', '₿', '40,000.00'),
        ('Ethereum', 'ETH', 'Ξ', '1,200.00'),
        ('Litecoin', 'LTC', 'Ł', '35.00'),
      ]) {
        final card = priceCard(code, price, 'EUR');
        Finder onCard(String text) =>
            find.descendant(of: card, matching: find.text(text));
        for (final text in [name, code, price, 'EUR']) {
          expectReadable(tester, onCard(text));
        }
        if (!inRows) continue;
        // A taller card or larger text can put the symbol behind the name
        // and the price, never behind the two codes: they would be too faint.
        for (final text in [name, price]) {
          expectReadable(
            tester,
            onCard(text),
            background: Color.alphaBlend(
              colourOf(tester, onCard(symbol)),
              backgroundOf(tester, onCard(text)),
            ),
          );
        }
        final ink = _inkOf(tester, onCard(symbol), symbol);
        for (final text in [code, 'EUR']) {
          expect(
            ink.overlaps(tester.getRect(onCard(text))),
            isFalse,
            reason: '$symbol lies behind $text',
          );
        }
      }
    }

    for (final (width, inRows) in [
      (1280.0, false),
      (700.0, true),
      (350.0, true),
    ]) {
      testWidgets('keeps every text at 4.5:1 or more, ${width.toInt()} wide', (
        tester,
      ) async {
        await pumpApp(tester, states['with prices']!, width: width);
        final dropdown = find.descendant(
          of: picker,
          matching: find.text('EUR'),
        );

        expectReadableCards(tester, inRows: inRows);
        final title = find.text('🤑 Coin Ticker');
        expectReadable(tester, title);
        expectReadable(tester, anyLabel);
        expectReadable(tester, dropdown);
        await hover(tester, find.byTooltip('Refresh'));
        expectReadable(tester, find.text('Refresh'));
      }, variant: windows);

      testWidgets('keeps every text at 4.5:1 or more after a failed load, '
          '${width.toInt()} wide', (tester) async {
        await pumpApp(tester, states['after a failed load']!, width: width);

        expectReadableCards(tester, inRows: inRows);
        expectReadable(tester, anyLabel);
        expect(
          colourOf(tester, anyLabel),
          isNot(colourOf(tester, find.text('🤑 Coin Ticker'))),
        );
        expectReadable(tester, find.text('No internet connection'));
        expectReadable(tester, find.text('Retry'));
      }, variant: windows);
    }

    testWidgets('keeps every text at 4.5:1 or more in the currency list', (
      tester,
    ) async {
      await pumpApp(tester, states['with prices']!);

      await openList(tester);

      // The menu paints itself; its rows mark the selected or focused one
      // with the theme's focus colour.
      expect(menuSurface(), paintsMenuSurface);
      final row = find.text('GBP');
      final highlight = Theme.of(tester.element(row)).focusColor;
      expectReadable(tester, row, background: currentLine);
      expectReadable(
        tester,
        row,
        background: Color.alphaBlend(highlight, currentLine),
      );
    }, variant: windows);

    testWidgets('keeps the app bar colour while content scrolls under it', (
      tester,
    ) async {
      await pumpApp(tester, states['with prices']!, width: 350, height: 200);
      // A corner of the bar with no text or icon on it, read from the screen:
      // the colour of its Material is not yet the one that is painted.
      Future<Color> barColour() async {
        final pixels = await _screenPixels(tester);
        return Color(0xFF000000 | (pixels.getUint32((4 * 350 + 4) * 4) >> 8));
      }

      expect(await barColour(), const Color(0xFF21222C));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
        greaterThan(0),
      );
      expect(await barColour(), const Color(0xFF21222C));
    }, variant: windows);
  });

  group('F13 layout', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);
    final picker = find.byType(DropdownButton<String>);

    // Price lengths depend on real glyph widths in all three weights.
    setUpAll(loadSegoeUi);

    CoinRatesSnapshot rates(String currency, double btc) => CoinRatesSnapshot(
      rates: [
        CoinRate(crypto: 'BTC', currency: currency, rate: btc),
        CoinRate(crypto: 'ETH', currency: currency, rate: 1234567.89),
        CoinRate(crypto: 'LTC', currency: currency, rate: 45678.9),
      ],
      loadedAt: loadedAt,
    );
    final longestRub = CoinRatesLoaded('RUB', rates('RUB', 99999999.99));
    final longestIdr = CoinRatesLoaded('IDR', rates('IDR', 1406250000));

    /// The real app, so text styles come from its own theme.
    Future<void> pumpApp(
      WidgetTester tester,
      CoinRatesState state, {
      required double width,
      required double height,
      double textScale = 1,
    }) {
      tester.view
        ..physicalSize = Size(width, height)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      sl.registerFactory<CoinRatesCubit>(() => cubit);
      addTearDown(sl.reset);
      when(() => cubit.state).thenReturn(state);
      return tester.pumpWidget(MyApp(startCurrency: state.currency));
    }

    Finder inCard(int i, String text) => find.descendant(
      of: find.byType(CryptoCard).at(i),
      matching: find.text(text),
    );

    List<Rect> cardRects(WidgetTester tester) => [
      for (var i = 0; i < 3; i++) tester.getRect(find.byType(CryptoCard).at(i)),
    ];

    /// The price is inside its card; `true` when it is drawn at full size,
    /// `false` when it was scaled down to fit.
    bool fullSize(WidgetTester tester, int i, String price) {
      final text = inCard(i, price);
      final rect = tester.getRect(text);
      final card = cardRects(tester)[i];
      expect(card.expandToInclude(rect), card, reason: '$price leaves');
      final width = tester.renderObject<RenderParagraph>(text).size.width;
      return (rect.width - width).abs() < 0.01;
    }

    void expectNoScrolling(WidgetTester tester) {
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        expect(state.position.maxScrollExtent, 0);
      }
    }

    for (final (width, textScale, shape, size) in [
      (1160.0, 1.0, 'three columns', 50.0),
      (1159.0, 1.0, 'three rows', 36.0),
      (540.0, 1.0, 'three rows', 36.0),
      (539.0, 1.0, 'three rows', 26.0),
      (1397.0, 1.25, 'three columns', 50.0),
      (1396.0, 1.25, 'three rows', 36.0),
      (618.0, 1.25, 'three rows', 36.0),
      (617.0, 1.25, 'three rows', 26.0),
      (370.0, 1.25, 'three rows', 26.0),
      (369.0, 1.25, 'three stacked rows', 26.0),
    ]) {
      testWidgets(
        'lays the cards out in $shape with the price at ${size.toInt()} px, '
        '${width.toInt()} wide, text at $textScale',
        (tester) async {
          await pumpApp(
            tester,
            longestRub,
            width: width,
            height: 470,
            textScale: textScale,
          );

          final cards = cardRects(tester);
          if (shape == 'three columns') {
            expect({for (final card in cards) card.top}, hasLength(1));
            expect({for (final card in cards) card.left}, hasLength(3));
            expect(cards[1].width, moreOrLessEquals(cards[0].width));
            expect(cards[1].left - cards[0].right, moreOrLessEquals(16));
          } else {
            expect({for (final card in cards) card.left}, hasLength(1));
            expect({for (final card in cards) card.top}, hasLength(3));
            expect(cards[1].height, moreOrLessEquals(cards[0].height));
            expect(cards[1].top - cards[0].bottom, moreOrLessEquals(8));
          }
          final price = inCard(0, '99,999,999.99');
          expect(
            tester.renderObject<RenderParagraph>(price).text.style!.fontSize,
            size,
          );
          final name = tester.getRect(inCard(0, 'Bitcoin'));
          final shown = tester.getRect(price);
          switch (shape) {
            case 'three columns':
              expect(shown.left, moreOrLessEquals(name.left));
              expect(shown.top, greaterThan(name.bottom));
            case 'three rows':
              expect(shown.left, greaterThan(name.right));
              expect(shown.right, moreOrLessEquals(cards[0].right - 18));
            default:
              expect(shown.left, moreOrLessEquals(name.left));
              expect(shown.top, greaterThanOrEqualTo(name.bottom));
          }
        },
        variant: windows,
      );
    }

    for (final (width, height) in [
      (1160.0, 470.0),
      (540.0, 470.0),
      (350.0, 470.0),
    ]) {
      for (final (state, price) in [
        (longestRub, '99,999,999.99'),
        (longestIdr, '1,406,250,000'),
      ]) {
        testWidgets('keeps the longest price whole at full size, $price '
            '${state.currency} at ${width.toInt()}x${height.toInt()}', (
          tester,
        ) async {
          await pumpApp(tester, state, width: width, height: height);

          expect(fullSize(tester, 0, price), isTrue);
          expectNoScrolling(tester);
          // Narrower means the semibold font is not the real one.
          if (width == 1160 && state.currency == 'RUB') {
            expect(tester.getRect(inCard(0, price)).width, greaterThan(300));
          }
        }, variant: windows);
      }
    }

    const symbols = ['₿', 'Ξ', 'Ł'];

    Rect inkIn(WidgetTester tester, int i) =>
        _inkOf(tester, inCard(i, symbols[i]), symbols[i]);

    /// The strokes of all three symbols are inside their cards, drawn at one
    /// size on one baseline.
    void expectWholeSymbols(WidgetTester tester) {
      final cards = cardRects(tester);
      final boxes = [
        for (var i = 0; i < 3; i++) tester.getRect(inCard(i, symbols[i])),
      ];
      for (var i = 0; i < 3; i++) {
        final ink = inkIn(tester, i);
        expect(
          cards[i].expandToInclude(ink),
          cards[i],
          reason: '${symbols[i]} is cut: $ink in ${cards[i]}',
        );
        expect(boxes[i].height, moreOrLessEquals(boxes[0].height));
        expect(
          boxes[i].top - cards[i].top,
          moreOrLessEquals(boxes[0].top - cards[0].top),
        );
      }
    }

    // The sizes of the design: the font size, the height of the bitcoin
    // strokes, and what is left under them.
    for (final (width, height, fontSize, inkHeight, below) in [
      (1160.0, 470.0, 35.0, 32.0, 7.0),
      (1264.0, 681.0, 201.0, 179.0, 24.0),
      (1920.0, 1010.0, 320.0, 285.0, 24.0),
      (350.0, 470.0, 60.0, 53.0, 11.0),
      (540.0, 470.0, 60.0, 53.0, 11.0),
    ]) {
      testWidgets('keeps the whole symbol inside each card, as large as its '
          'height allows, ${width.toInt()}x${height.toInt()}', (tester) async {
        await pumpApp(tester, longestRub, width: width, height: height);

        expectWholeSymbols(tester);
        final ink = inkIn(tester, 0);
        expect(
          tester.getRect(inCard(0, '₿')).height,
          moreOrLessEquals(fontSize, epsilon: 1),
        );
        expect(ink.height, moreOrLessEquals(inkHeight, epsilon: 1));
        expect(
          cardRects(tester)[0].bottom - ink.bottom,
          moreOrLessEquals(below, epsilon: 1),
        );
      }, variant: windows);
    }

    /// The box of the pixels that change when the text [symbol] finds is not
    /// painted: what is seen of its strokes, after the card has clipped them.
    Future<Rect> paintedInk(WidgetTester tester, Finder symbol) async {
      final paragraph = tester.renderObject<RenderParagraph>(symbol);
      final original = paragraph.text as TextSpan;
      final shown = await _screenPixels(tester);
      paragraph.text = TextSpan(
        text: original.text,
        style: original.style!.copyWith(color: Colors.transparent),
      );
      await tester.pump();
      final hidden = await _screenPixels(tester);
      paragraph.text = original;
      await tester.pump();

      final width = tester.view.physicalSize.width.toInt();
      Rect? ink;
      for (var i = 0; i < shown.lengthInBytes ~/ 4; i++) {
        if (shown.getUint32(i * 4) == hidden.getUint32(i * 4)) continue;
        final pixel = Offset((i % width).toDouble(), (i ~/ width).toDouble());
        final box = pixel & const Size(1, 1);
        ink = ink?.expandToInclude(box) ?? box;
      }
      expect(ink, isNotNull, reason: '$symbol paints nothing');
      return ink!;
    }

    // The table of the strokes above is written by hand; this looks at what is
    // painted.
    for (final (width, height, shape) in [
      (1264.0, 681.0, 'three columns'),
      (350.0, 470.0, 'three rows'),
    ]) {
      testWidgets('paints no stroke of a symbol on the edge of its card in '
          '$shape, ${width.toInt()}x${height.toInt()}', (tester) async {
        await pumpApp(tester, longestRub, width: width, height: height);

        final cards = cardRects(tester);
        for (var i = 0; i < 3; i++) {
          final ink = await paintedInk(tester, inCard(i, symbols[i]));
          // One pixel in from the edge: a stroke that the card cuts ends on it.
          final inside = cards[i].deflate(1);
          expect(
            inside.expandToInclude(ink),
            inside,
            reason: '${symbols[i]} reaches the edge: $ink in ${cards[i]}',
          );
          // A clip inside the card keeps the edge free and still cuts.
          final drawn = inkIn(tester, i);
          final reason = '${symbols[i]} is painted $ink, drawn $drawn';
          expect(
            ink.top,
            moreOrLessEquals(drawn.top, epsilon: 1.5),
            reason: reason,
          );
          expect(
            ink.bottom,
            moreOrLessEquals(drawn.bottom, epsilon: 1.5),
            reason: reason,
          );
        }
      }, variant: windows);
    }

    for (final (width, height, gap) in [
      (1160.0, 470.0, 7.0),
      (1264.0, 681.0, 53.0),
      (1920.0, 1010.0, 276.0),
    ]) {
      testWidgets('never draws the symbol behind text in three columns, '
          '${width.toInt()}x${height.toInt()}', (tester) async {
        await pumpApp(tester, longestRub, width: width, height: height);

        for (var i = 0; i < 3; i++) {
          final currency = tester.getRect(inCard(i, 'RUB'));
          expect(inkIn(tester, i).top, greaterThan(currency.bottom));
          expect(
            tester.getRect(inCard(i, symbols[i])).center.dx,
            moreOrLessEquals(cardRects(tester)[i].center.dx),
          );
        }
        expect(
          inkIn(tester, 0).top - tester.getRect(inCard(0, 'RUB')).bottom,
          moreOrLessEquals(gap, epsilon: 1),
        );
      }, variant: windows);
    }

    // Under 35 of height the symbol would be only a dot. Only larger text in
    // a low window leaves that little.
    for (final (height, drawn) in [(488.0, true), (487.0, false)]) {
      testWidgets('${drawn ? 'draws' : 'leaves out'} the symbol of three '
          'columns, ${height.toInt()} high, text at 1.25', (tester) async {
        await pumpApp(
          tester,
          longestRub,
          width: 1397,
          height: height,
          textScale: 1.25,
        );

        final room =
            cardRects(tester)[0].bottom -
            tester.getRect(inCard(0, 'RUB')).bottom;
        expect(room, moreOrLessEquals(drawn ? 35 : 34, epsilon: 0.5));
        for (var i = 0; i < 3; i++) {
          // The box the symbol is scaled into: empty paints nothing.
          final box = tester.getSize(
            find.ancestor(
              of: inCard(i, symbols[i]),
              matching: find.byType(FittedBox),
            ),
          );
          expect(box.isEmpty, !drawn);
        }
        if (drawn) expectWholeSymbols(tester);
      }, variant: windows);
    }

    for (final width in [540.0, 700.0]) {
      testWidgets('centres the symbol left of the middle of a row, '
          '${width.toInt()} wide', (tester) async {
        await pumpApp(tester, longestRub, width: width, height: 470);

        for (var i = 0; i < 3; i++) {
          final card = cardRects(tester)[i];
          expect(
            tester.getRect(inCard(i, symbols[i])).center.dx,
            moreOrLessEquals(card.center.dx - 46),
          );
        }
        expect(
          inkIn(tester, 0).center.dy,
          moreOrLessEquals(cardRects(tester)[0].center.dy, epsilon: 0.5),
        );
      }, variant: windows);
    }

    for (final (width, textScale) in [(369.0, 1.25), (350.0, 2.25)]) {
      testWidgets('centres the whole symbol in a stacked card, '
          '${width.toInt()} wide, text at $textScale', (tester) async {
        await pumpApp(
          tester,
          longestRub,
          width: width,
          height: 470,
          textScale: textScale,
        );

        expectWholeSymbols(tester);
        for (var i = 0; i < 3; i++) {
          final card = cardRects(tester)[i];
          expect(
            tester.getRect(inCard(i, symbols[i])).center.dx,
            moreOrLessEquals(card.center.dx),
          );
          expect(
            inkIn(tester, i).overlaps(
              tester.getRect(inCard(i, const ['BTC', 'ETH', 'LTC'][i])),
            ),
            isFalse,
          );
          expect(
            inkIn(tester, i).overlaps(tester.getRect(inCard(i, 'RUB'))),
            isFalse,
          );
        }
        expect(
          inkIn(tester, 0).center.dy,
          moreOrLessEquals(cardRects(tester)[0].center.dy, epsilon: 0.5),
        );
      }, variant: windows);
    }

    for (final width in [350.0, 540.0]) {
      for (final (state, price) in [
        (longestRub, '99,999,999.99'),
        (longestIdr, '1,406,250,000'),
      ]) {
        testWidgets('draws the symbol over no text, $price '
            '${state.currency} at ${width.toInt()}x470', (tester) async {
          await pumpApp(tester, state, width: width, height: 470);

          for (final (i, (name, code)) in [
            ('Bitcoin', 'BTC'),
            ('Ethereum', 'ETH'),
            ('Litecoin', 'LTC'),
          ].indexed) {
            final ink = inkIn(tester, i);
            for (final text in [
              name,
              code,
              if (i == 0) price,
              if (i == 1) '1,234,567.89',
              if (i == 2) '45,678.90',
              state.currency,
            ]) {
              // IDR has no decimals.
              final shown = state.currency == 'IDR'
                  ? switch (text) {
                      '1,234,567.89' => '1,234,568',
                      '45,678.90' => '45,679',
                      _ => text,
                    }
                  : text;
              expect(
                ink.overlaps(tester.getRect(inCard(i, shown))),
                isFalse,
                reason: '${symbols[i]} lies behind $shown',
              );
            }
          }
        }, variant: windows);
      }
    }

    testWidgets('stacks the card and shrinks the price instead of cutting it', (
      tester,
    ) async {
      await pumpApp(
        tester,
        longestRub,
        width: 350,
        height: 470,
        textScale: 2.25,
      );

      expect(fullSize(tester, 0, '99,999,999.99'), isFalse);
      final name = tester.getRect(inCard(0, 'Bitcoin'));
      final code = tester.getRect(inCard(0, 'BTC'));
      final price = tester.getRect(inCard(0, '99,999,999.99'));
      expect(code.left, greaterThan(name.right));
      expect(price.left, moreOrLessEquals(name.left));
      expect(price.top, greaterThanOrEqualTo(name.bottom));
      expect(
        tester.getRect(inCard(0, 'RUB')).top,
        greaterThanOrEqualTo(price.bottom),
      );

      await tester.scrollUntilVisible(picker, 50);
      await tester.pumpAndSettle();
      expect(picker.hitTestable(), findsOneWidget);
    }, variant: windows);
  });

  group('F10 stale error SnackBar', () {
    const message = 'No internet connection';
    late StreamController<CoinRatesState> states;

    setUp(() {
      states = StreamController<CoinRatesState>();
      addTearDown(states.close);
      whenListen(
        cubit,
        states.stream,
        initialState: const CoinRatesLoading('EUR'),
      );
      // Like the real Cubit, starting a load emits Loading first.
      when(() => cubit.fetchRates(any())).thenAnswer((invocation) async {
        final currency = invocation.positionalArguments.first as String;
        states.add(CoinRatesLoading(currency));
      });
    });

    /// Opens the screen and shows the error SnackBar of a failed EUR load.
    Future<void> showError(WidgetTester tester) async {
      await pumpScreen(tester, const CoinRatesLoading('EUR'));
      states.add(const CoinRatesError('EUR', message));
      await tester.pump(); // deliver the error state
      await tester.pump(const Duration(seconds: 1)); // SnackBar slides in
      expect(find.text(message), findsOneWidget);
    }

    for (final (source, currency, startLoad)
        in <(String, String, Future<void> Function(WidgetTester))>[
          ('Refresh', 'EUR', (t) => t.tap(find.byTooltip('Refresh'))),
          ('Retry', 'EUR', (t) => t.tap(find.text('Retry'))),
          (
            'the currency picker',
            'GBP',
            (t) async {
              await t.tap(find.byType(DropdownButton<String>));
              // The progress bar never settles, so wait out the menu animation.
              await t.pump();
              await t.pump(const Duration(milliseconds: 500));
              await t.tap(find.text('GBP').last);
            },
          ),
        ]) {
      testWidgets(
        'hides the error SnackBar as soon as a load starts from $source',
        (tester) async {
          await showError(tester);

          await startLoad(tester);
          await tester.pump(); // deliver the Loading state
          await tester.pump(const Duration(seconds: 1)); // SnackBar slides out

          expect(find.text(message), findsNothing);
          verify(() => cubit.fetchRates(currency)).called(1);
        },
      );
    }
  });
}

/// Reads `constexpr int <name> = <value>;` from the Windows runner, where
/// the F11 minimum window size is set. Paths are relative to the package
/// root, the directory `flutter test` runs in.
int _readRunnerConstant(String name) {
  const path = 'windows/runner/flutter_window.cpp';
  final matches = RegExp(
    '^constexpr int $name = (\\d+);\$',
    multiLine: true,
  ).allMatches(File(path).readAsStringSync()).toList();
  if (matches.length != 1) {
    fail('Expected exactly one line "constexpr int $name = <n>;" in $path.');
  }
  return int.parse(matches.single.group(1)!);
}
