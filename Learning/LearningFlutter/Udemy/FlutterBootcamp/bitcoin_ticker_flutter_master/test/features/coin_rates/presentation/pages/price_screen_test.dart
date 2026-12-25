import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRatesCubit extends MockCubit<CoinRatesState>
    implements CoinRatesCubit {}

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

    expect(find.text('1 BTC = 40,000.00 EUR'), findsOneWidget);
    expect(find.text('1 LTC = 35.00 EUR'), findsOneWidget);
  });

  testWidgets('shows a placeholder until rates are loaded', (tester) async {
    await pumpScreen(tester, const CoinRatesLoading('EUR'));

    expect(find.text('1 BTC = ? EUR'), findsOneWidget);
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

        expect(find.text('1 BTC = 40,000.00 EUR'), findsOneWidget);
        expect(find.text(label), findsOneWidget);
        final appName = colourOf(tester, find.text('🤑 Coin Ticker'));
        final shown = colourOf(tester, find.text(label));
        if (colour == 'normal') {
          expect(shown, appName);
        } else {
          expect(shown, isNot(appName));
          expect(shown, Colors.amber);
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

        expect(find.text('1 BTC = ? EUR'), findsOneWidget);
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

      expect(find.text('1 BTC = 40,000.00 EUR'), findsOneWidget);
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

    testWidgets('keeps both label colours readable on the app bar', (
      tester,
    ) async {
      // The real app, so the colours come from its own theme.
      sl.registerFactory<CoinRatesCubit>(() => cubit);
      addTearDown(sl.reset);
      final states = StreamController<CoinRatesState>();
      addTearDown(states.close);
      final loaded = CoinRatesLoaded('EUR', eurRates);
      when(() => cubit.state).thenReturn(loaded);
      whenListen(cubit, states.stream, initialState: loaded);
      await tester.pumpWidget(const MyApp(startCurrency: 'EUR'));

      double contrastWithBar() {
        final text = colourOf(tester, anyLabel);
        final bar = tester
            .widget<Material>(
              find
                  .descendant(
                    of: find.byType(AppBar),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color!;
        expect(text.a, 1);
        expect(bar.a, 1);
        final a = text.computeLuminance();
        final b = bar.computeLuminance();
        return (max(a, b) + 0.05) / (min(a, b) + 0.05);
      }

      final normal = colourOf(tester, anyLabel);
      expect(contrastWithBar(), greaterThanOrEqualTo(4.5));

      states.add(
        CoinRatesError('EUR', 'No internet connection', snapshot: eurRates),
      );
      await tester.pump();

      expect(colourOf(tester, anyLabel), isNot(normal));
      expect(contrastWithBar(), greaterThanOrEqualTo(4.5));
    });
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
        // The emoji of the app name comes from its own font, and is less than
        // half as wide without it.
        for (final (family, name) in [
          ('Segoe UI', 'segoeui.ttf'),
          ('Segoe UI Emoji', 'seguiemj.ttf'),
        ]) {
          final path = '${Platform.environment['WINDIR']}\\Fonts\\$name';
          final file = File(path);
          if (!file.existsSync()) {
            fail('$family not found at $path; F11 tests measure with it.');
          }
          final bytes = file.readAsBytesSync();
          await (FontLoader(
            family,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        }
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
      final longestPrice = '1 BTC = ${formatPrice(99999999.99, 'RUB')}';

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

          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(longestPrice),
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
      expect(find.text('1 BTC = 40,000.00 EUR'), findsOneWidget);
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
