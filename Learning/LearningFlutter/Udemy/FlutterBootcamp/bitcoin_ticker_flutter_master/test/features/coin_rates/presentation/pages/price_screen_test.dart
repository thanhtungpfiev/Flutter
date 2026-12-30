import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/console_level_panel.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_button.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_panel.dart';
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

import '../../../../helpers/currency_panel.dart';
import '../../../../helpers/price_card.dart';
import '../../../../helpers/segoe_ui.dart';
import '../../../../helpers/settings_panel.dart';

class MockCoinRatesCubit extends MockCubit<CoinRatesState>
    implements CoinRatesCubit {}

class MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

class MockThemeCubit extends MockCubit<ThemeChoice> implements ThemeCubit {}

MockThemeCubit _themeCubit(ThemeChoice choice) {
  final themes = MockThemeCubit();
  whenListen(themes, const Stream<ThemeChoice>.empty(), initialState: choice);
  return themes;
}

/// For the tests of the whole app, which builds its own cubit.
void _registerThemeCubit() =>
    sl.registerFactoryParam<ThemeCubit, ThemeChoice, void>(
      (choice, _) => _themeCubit(choice),
    );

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

/// What a screen reader comes across, going through the whole window.
List<String> _reachableLabels(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node
        .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
        .forEach(visit);
  }

  visit(
    tester.binding.renderViews.single.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return labels;
}

void main() {
  late MockCoinRatesCubit cubit;
  late MockSettingsCubit settings;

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
    settings = MockSettingsCubit();
    whenListen(
      settings,
      const Stream<SettingsState>.empty(),
      initialState: const SettingsState(
        fileLevel: LogThreshold.info,
        consoleLevel: LogThreshold.info,
        fileStatus: (fileName: null, cannotWrite: true),
      ),
    );
    when(() => settings.version).thenReturn('1.4.0+5');
    when(() => settings.readLogSize()).thenAnswer((_) async {});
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
        theme: theme ?? appTheme(Brightness.dark),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<CoinRatesCubit>.value(value: cubit),
            BlocProvider<SettingsCubit>.value(value: settings),
            BlocProvider<ThemeCubit>(
              create: (_) => _themeCubit(ThemeChoice.system),
            ),
          ],
          child: screen ?? PriceScreen(gmtOffsetAt: gmtPlus7, hasConsole: true),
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
        expect(
          colourOf(tester, find.text(label)),
          colour == 'normal'
              ? const Color(0xFFF8F8F2)
              : const Color(0xFFFFB86C),
        );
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
    testWidgets(
      'greys out the picker and keeps showing the currency being loaded',
      (tester) async {
        await pumpScreen(tester, const CoinRatesLoading('EUR'));

        final shownCurrency = find.descendant(
          of: currencyButton,
          matching: find.text('EUR'),
        );
        expect(shownCurrency, findsOneWidget);
        expect(
          tester
              .widget<Opacity>(
                find
                    .ancestor(
                      of: currencyButton,
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          0.45,
        );
        expect(
          tester
              .widget<Opacity>(
                find
                    .ancestor(
                      of: find.byTooltip('Refresh'),
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          0.45,
        );
      },
    );

    testWidgets('does not open the currency panel while loading', (
      tester,
    ) async {
      await pumpScreen(tester, const CoinRatesLoading('EUR'));

      await tester.tap(currencyButton);
      await tester.pump();

      expect(find.byType(CurrencyPanel), findsNothing);
      verifyNever(() => cubit.restartAutoRefresh());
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

        await pickCurrency(tester, 'GBP');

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

    for (final (width, height) in [
      (500.0, 400.0),
      (300.0, 300.0),
      (300.0, 200.0),
    ]) {
      testWidgets('${width.toInt()}x${height.toInt()}: no overflow, no card '
          'behind the bar at the end of the scroll', (tester) async {
        resizeWindow(tester, width, height);

        // A RenderFlex overflow is reported as a test failure by itself.
        await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();

        expect(currencyButton.hitTestable(), findsOneWidget);
        final bar = tester.getRect(find.byType(BottomBar));
        for (var i = 0; i < 3; i++) {
          expect(
            tester.getRect(find.byType(CryptoCard).at(i)).bottom,
            lessThanOrEqualTo(bar.top),
          );
        }
      });
    }

    testWidgets('1280x720: keeps the bar pinned to the bottom', (tester) async {
      resizeWindow(tester, 1280, 720);

      await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

      expect(tester.getRect(find.byType(BottomBar)).bottom, 720 - 44);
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

      testWidgets('fits every price card and the bottom bar without scrolling '
          'at the minimum window size', (tester) async {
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
          find.byType(BottomBar),
        ]) {
          final rect = tester.getRect(widget);
          expect(window.intersect(rect), rect);
        }
        expect(currencyButton.hitTestable(), findsOneWidget);
      }, variant: windows);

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
          theme: appTheme(Brightness.dark),
          screen: PriceScreen(gmtOffsetAt: longestZone),
        );
      }

      void expectUncut(WidgetTester tester, Finder text) {
        final paragraph = tester.renderObject<RenderParagraph>(text);
        final painter = TextPainter(
          text: paragraph.text,
          textDirection: TextDirection.ltr,
          textScaler: paragraph.textScaler,
        )..layout(maxWidth: paragraph.size.width);
        addTearDown(painter.dispose);
        expect(
          paragraph.size.height,
          greaterThanOrEqualTo(painter.height - 0.5),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
      }

      /// The whole label, on the bar, between the two buttons, and Refresh
      /// inside the window.
      void expectWholeLabelAndRefresh(WidgetTester tester, double width) {
        expect(
          tester.widget<Text>(anyLabel).data!.replaceAll('\n', ' '),
          longestLabel,
        );
        expectUncut(tester, anyLabel);
        final bar = tester.getRect(find.byType(BottomBar));
        final labelRect = tester.getRect(anyLabel);
        expect(bar.expandToInclude(labelRect), bar);
        final button = tester.getRect(
          find.widgetWithIcon(IconButton, Icons.refresh),
        );
        expect(labelRect.overlaps(button), isFalse);
        expect(button.right, lessThanOrEqualTo(width));
      }

      testWidgets(
        'fits the label on two lines and Refresh on the bottom bar at the '
        'minimum window size',
        (tester) async {
          await pumpBar(tester, minWidth);

          expectWholeLabelAndRefresh(tester, minWidth);
          expect(tester.widget<Text>(anyLabel).data!.split('\n'), hasLength(2));
        },
        variant: windows,
      );

      testWidgets(
        'keeps the whole label and Refresh in the window at the largest '
        'Windows text size, at the minimum window size',
        (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2.25;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await pumpBar(tester, minWidth);

          expectWholeLabelAndRefresh(tester, minWidth);
        },
        variant: windows,
      );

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

          await pickCurrency(tester, 'RON');

          verify(() => cubit.fetchRates('RON')).called(1);
        },
        variant: windows,
      );
    });
  });

  testWidgets('retries the same currency from Retry', (tester) async {
    whenListen(
      cubit,
      Stream.value(const CoinRatesError('EUR', 'No internet connection')),
      initialState: const CoinRatesLoading('EUR'),
    );
    await pumpScreen(tester, const CoinRatesLoading('EUR'));
    await tester.pump(); // deliver the error state

    expect(find.text('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Retry'));

    verify(() => cubit.fetchRates('EUR')).called(1);
  });

  group('F8 auto refresh', () {
    testWidgets('shows nothing for a failed auto refresh, only the prices '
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

      expect(find.byType(ErrorNotice), findsNothing);
      expect(priceCard('BTC', '40,000.00', 'EUR'), findsOneWidget);
      expect(find.text(label), findsOneWidget);
    });

    testWidgets('counts the 60 seconds again when the panel opens', (
      tester,
    ) async {
      await pumpScreen(tester, CoinRatesLoaded('EUR', eurRates));

      await tester.tap(currencyButton);
      await tester.pumpAndSettle();

      verify(() => cubit.restartAutoRefresh()).called(1);
      verifyNever(() => cubit.fetchRates(any()));
    });
  });

  // Written here, not read from the app: the palette of each requirement and
  // its mixes. In the dark one these are the foreground at 80% on the card and
  // at 8% on the screen (the ground of the gear).
  const darkAllowed = [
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
    Color(0xFF2B2C32),
  ];
  const lightAllowed = [
    // Alucard Classic.
    Color(0xFFFFFBEB),
    Color(0xFFEFEDDC),
    Color(0xFFECE9DF),
    Color(0xFFDEDCCF),
    Color(0xFFCECCC0),
    Color(0xFFBCBAB3),
    Color(0xFFCFCFDE),
    Color(0xFF1F1F1F),
    Color(0xFF6C664B),
    Color(0xFF644AC9),
    Color(0xFFA3144D),
    Color(0xFF036A96),
    Color(0xFF14710A),
    Color(0xFFA34D14),
    Color(0xFF846E15),
    Color(0xFFCB3A2A),
    // Its mixes.
    Color(0xFF595440),
    Color(0xFF7B3F17),
    Color(0xFF0E4C66),
    Color(0xFF175D0F),
    Color(0xFF992536),
    Color(0xFFEDE9DB),
  ];

  for (final scheme in [
    (
      group: 'F13 colours',
      mode: ThemeChoice.dark,
      palette: 'Dracula',
      allowed: darkAllowed,
      tint: const Color(0xFF21222C).withValues(alpha: 0.78),
      // Behind glass lies, at worst, the colour of the price text.
      worst: const Color(0xFFF8F8F2),
      progress: const Color(0xFF50FA7B),
      warning: const Color(0xFFFFB86C),
      accent: const Color(0xFFBD93F9),
    ),
    (
      group: 'F14 light colours',
      mode: ThemeChoice.light,
      palette: 'Alucard',
      allowed: lightAllowed,
      tint: const Color(0xFFFFFBEB).withValues(alpha: 0.78),
      worst: const Color(0xFF1F1F1F),
      progress: const Color(0xFF14710A),
      warning: const Color(0xFF7B3F17),
      accent: const Color(0xFF644AC9),
    ),
  ]) {
    group(scheme.group, () {
      final allowed = scheme.allowed;
      final windows = TargetPlatformVariant.only(TargetPlatform.windows);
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
        if (!sl.isRegistered<CoinRatesCubit>()) {
          sl
            ..registerFactory<CoinRatesCubit>(() => cubit)
            ..registerFactory<SettingsCubit>(() => settings);
          _registerThemeCubit();
          addTearDown(sl.reset);
        }
        // An error arrives after a load, as it does in the app.
        final initial = state is CoinRatesError
            ? const CoinRatesLoading('EUR')
            : state;
        when(() => cubit.state).thenReturn(initial);
        whenListen(cubit, Stream.value(state), initialState: initial);
        await tester.pumpWidget(
          MyApp(
            startCurrency: 'EUR',
            hasConsole: true,
            startTheme: scheme.mode,
          ),
        );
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

      Future<void> openPanel(WidgetTester tester) async {
        await tester.tap(currencyButton);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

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
            'draws every colour from the ${scheme.palette} palette, ${width.toInt()} wide '
            '$name',
            (tester) async {
              await pumpApp(tester, state, width: width);

              expectPalette(tester);
              if (state is CoinRatesLoading) {
                expect(
                  find.byType(LinearProgressIndicator),
                  // Only the moving part: the bar has no track.
                  paints..rect(color: scheme.progress),
                );
              }
            },
            variant: windows,
          );
        }

        testWidgets(
          'draws every colour from the ${scheme.palette} palette, ${width.toInt()} wide '
          'with the currency panel open',
          (tester) async {
            await pumpApp(tester, states['with prices']!, width: width);

            await openPanel(tester);

            expect(currencyTile('GBP'), findsOneWidget);
            expectPalette(tester);
          },
          variant: windows,
        );

        testWidgets(
          'draws every colour from the ${scheme.palette} palette, ${width.toInt()} wide '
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
          // Behind glass lies, at worst, the colour of the price text.
          if (ancestor.widget is GlassPanel) {
            layers.add(scheme.worst);
            return false;
          }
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

      void expectReadable(
        WidgetTester tester,
        Finder text, {
        Color? background,
      }) {
        expect(
          contrast(
            colourOf(tester, text),
            background ?? backgroundOf(tester, text),
          ),
          greaterThanOrEqualTo(4.5),
          reason: '$text',
        );
      }

      void expectReadableCards(
        WidgetTester tester, {
        required bool inRows,
        List<String> prices = const ['40,000.00', '1,200.00', '35.00'],
      }) {
        for (final (index, (name, code, symbol)) in const [
          ('Bitcoin', 'BTC', '₿'),
          ('Ethereum', 'ETH', 'Ξ'),
          ('Litecoin', 'LTC', 'Ł'),
        ].indexed) {
          final price = prices[index];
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
        testWidgets(
          'keeps every text at 4.5:1 or more, ${width.toInt()} wide',
          (tester) async {
            await pumpApp(tester, states['with prices']!, width: width);
            expect(
              backgroundOf(tester, anyLabel),
              Color.alphaBlend(scheme.tint, scheme.worst),
            );
            // The text itself, not the Semantics its screen reader label adds.
            final buttonCode = find.descendant(
              of: find.descendant(
                of: currencyButton,
                matching: find.text('EUR'),
              ),
              matching: find.byType(RichText),
            );

            expectReadableCards(tester, inRows: inRows);
            expectReadable(tester, anyLabel);
            expectReadable(tester, buttonCode);
            await hover(tester, find.byTooltip('Refresh'));
            expectReadable(tester, find.text('Refresh'));
          },
          variant: windows,
        );

        testWidgets('keeps every text at 4.5:1 or more with no data, '
            '${width.toInt()} wide', (tester) async {
          await pumpApp(
            tester,
            const CoinRatesError('EUR', 'No internet connection'),
            width: width,
          );

          expectPalette(tester);
          expectReadableCards(tester, inRows: inRows, prices: ['?', '?', '?']);
          expect(anyLabel, findsNothing);
          expectReadable(tester, find.text('No internet connection'));
          expectReadable(tester, find.text('Retry'));
        }, variant: windows);

        testWidgets('keeps every text at 4.5:1 or more with old prices, '
            '${width.toInt()} wide', (tester) async {
          await pumpApp(
            tester,
            CoinRatesError(
              'EUR',
              'No internet connection',
              snapshot: eurRates,
              isSilent: true,
            ),
            width: width,
          );

          expectPalette(tester);
          expectReadableCards(tester, inRows: inRows);
          expectReadable(tester, anyLabel);
          expect(colourOf(tester, anyLabel), scheme.warning);
          expect(find.text('Retry'), findsNothing);
        }, variant: windows);

        testWidgets('keeps Retry at 4.5:1 or more under the mouse, '
            '${width.toInt()} wide', (tester) async {
          await pumpApp(tester, states['after a failed load']!, width: width);

          await hover(tester, find.text('Retry'));

          expectPalette(tester);
          expectReadable(tester, find.text('Retry'));
        }, variant: windows);

        testWidgets('keeps every text at 4.5:1 or more after a failed load, '
            '${width.toInt()} wide', (tester) async {
          await pumpApp(tester, states['after a failed load']!, width: width);

          expectReadableCards(tester, inRows: inRows);
          expectReadable(tester, anyLabel);
          expect(colourOf(tester, anyLabel), scheme.warning);
          expectReadable(tester, find.text('No internet connection'));
          expectReadable(tester, find.text('Retry'));
        }, variant: windows);
      }

      testWidgets('keeps every text at 4.5:1 or more in the currency panel', (
        tester,
      ) async {
        await pumpApp(tester, states['with prices']!);

        await openPanel(tester);

        for (final code in currenciesList) {
          expectReadable(tester, currencyTile(code));
        }
        expect(backgroundOf(tester, currencyTile('EUR')), scheme.accent);
        expect(
          backgroundOf(tester, currencyTile('GBP')),
          Color.alphaBlend(scheme.tint, scheme.worst),
        );
      }, variant: windows);
    });
  }

  group('F14 light theme', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);
    const sizes = [Size(1280, 720), Size(700, 600), Size(350, 470)];
    setUpAll(loadSegoeUi);

    Future<void> pumpThemed(
      WidgetTester tester,
      ThemeChoice mode,
      Size size, {
      CoinRatesState? state,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      if (!sl.isRegistered<CoinRatesCubit>()) {
        sl
          ..registerFactory<CoinRatesCubit>(() => cubit)
          ..registerFactory<SettingsCubit>(() => settings);
        _registerThemeCubit();
        addTearDown(sl.reset);
      }
      when(
        () => cubit.state,
      ).thenReturn(state ?? CoinRatesLoaded('EUR', eurRates));
      // Gone first: `startTheme` is read only when the cubit is created.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MyApp(startCurrency: 'EUR', hasConsole: true, startTheme: mode),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    /// Where each text lies and how large it is.
    List<(String, Rect, double?)> textsOf(WidgetTester tester) => [
      for (final element in find.byType(RichText).evaluate())
        (
          (element.widget as RichText).text.toPlainText(),
          tester.getRect(find.byElementPredicate((e) => e == element)),
          (element.widget as RichText).text.style!.fontSize,
        ),
    ];

    List<Object?> filtersOf(WidgetTester tester) => [
      for (final glass in tester.widgetList<BackdropFilter>(
        find.byType(BackdropFilter),
      ))
        glass.filter,
    ];

    for (final size in sizes) {
      testWidgets('the window is lighter than the cards, '
          '${size.width.toInt()} wide', (tester) async {
        await pumpThemed(tester, ThemeChoice.light, size);

        final window = Theme.of(
          tester.element(find.byType(PriceScreen)),
        ).scaffoldBackgroundColor;
        final card = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(CryptoCard),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(window, const Color(0xFFFFFBEB));
        expect(
          window.computeLuminance(),
          greaterThan(card.color!.computeLuminance()),
        );
      }, variant: windows);

      testWidgets('the light theme moves and resizes no text, '
          '${size.width.toInt()} wide', (tester) async {
        await pumpThemed(tester, ThemeChoice.dark, size);
        final texts = textsOf(tester);
        final filters = filtersOf(tester);

        await pumpThemed(tester, ThemeChoice.light, size);

        expect(texts, isNotEmpty);
        expect(textsOf(tester), texts);
        expect(filtersOf(tester), filters);
      }, variant: windows);
    }

    final layers = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox &&
          widget.color == const Color(0xFF1F1F1F).withValues(alpha: 0.5),
    );

    for (final (name, open) in [
      ('Settings', openSettings),
      ('Console log level', pressConsoleShortcut),
    ]) {
      testWidgets('dims the window once behind $name in the light theme', (
        tester,
      ) async {
        await pumpThemed(tester, ThemeChoice.light, sizes.first);
        expect(layers, findsNothing);

        await open(tester);

        expect(layers, findsOneWidget);
        expect(tester.getRect(layers), Offset.zero & sizes.first);
      }, variant: windows);
    }

    testWidgets('does not dim the window behind the currency panel', (
      tester,
    ) async {
      await pumpThemed(tester, ThemeChoice.light, sizes.first);

      await tester.tap(currencyButton);
      await tester.pump();

      expect(currencyTile('GBP'), findsOneWidget);
      expect(layers, findsNothing);
    }, variant: windows);
  });

  group('F13 layout', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);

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
      _registerThemeCubit();
      addTearDown(sl.reset);
      when(() => cubit.state).thenReturn(state);
      return tester.pumpWidget(
        MyApp(
          startCurrency: state.currency,
          hasConsole: false,
          startTheme: ThemeChoice.dark,
        ),
      );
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
      (1160.0, 470.0, 87.0, 78.0, 105.0),
      (1264.0, 681.0, 253.0, 225.0, 112.0),
      (1920.0, 1010.0, 320.0, 285.0, 112.0),
      (350.0, 470.0, 80.0, 71.0, 15.0),
      (540.0, 470.0, 80.0, 71.0, 15.0),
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
      // The glass of the bar blurs what is under it, so a change of the
      // symbol also shows up inside the bar; the strokes end above it.
      final barTop = tester.getRect(find.byType(BottomBar)).top;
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
        if (pixel.dy >= barTop) continue;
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
      (1160.0, 470.0, 17.0),
      (1264.0, 681.0, 73.0),
      (1920.0, 1010.0, 342.0),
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
    for (final (height, drawn) in [(533.0, true), (532.0, false)]) {
      testWidgets('${drawn ? 'draws' : 'leaves out'} the symbol of three '
          'columns, ${height.toInt()} high, text at 2.25', (tester) async {
        await pumpApp(
          tester,
          longestRub,
          width: 2345,
          height: height,
          textScale: 2.25,
        );

        // The 88 at the foot of a card lies under the bar.
        final room =
            cardRects(tester)[0].bottom -
            88 -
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
    }, variant: windows);
  });

  group('F10 stale error', () {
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

    /// Opens the screen and shows the error of a failed EUR load.
    Future<void> showError(WidgetTester tester) async {
      await pumpScreen(tester, const CoinRatesLoading('EUR'));
      states.add(const CoinRatesError('EUR', message));
      await tester.pump(); // deliver the error state
      expect(find.text(message), findsOneWidget);
    }

    for (final (source, currency, startLoad)
        in <(String, String, Future<void> Function(WidgetTester))>[
          ('Refresh', 'EUR', (t) => t.tap(find.byTooltip('Refresh'))),
          ('Retry', 'EUR', (t) => t.tap(find.text('Retry'))),
          ('the currency picker', 'GBP', (t) => pickCurrency(t, 'GBP')),
        ]) {
      testWidgets('hides the error as soon as a load starts from $source', (
        tester,
      ) async {
        await showError(tester);

        await startLoad(tester);
        await tester.pump(); // deliver the Loading state

        expect(find.text(message), findsNothing);
        verify(() => cubit.fetchRates(currency)).called(1);
      });
    }

    testWidgets('keeps the error while no load starts', (tester) async {
      await showError(tester);

      await tester.pump(const Duration(minutes: 5));

      expect(find.text(message), findsOneWidget);
    });
  });

  group('F13 bottom bar', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);
    const message = 'Too many requests, try again in a minute';

    setUpAll(loadSegoeUi);

    // One more digit than any price of today, and the widest label.
    final longest = CoinRatesSnapshot(
      rates: const [
        CoinRate(crypto: 'BTC', currency: 'RUB', rate: 99999999.99),
        CoinRate(crypto: 'ETH', currency: 'RUB', rate: 1234567.89),
        CoinRate(crypto: 'LTC', currency: 'RUB', rate: 45678.9),
      ],
      loadedAt: DateTime.utc(2026, 5, 28, 11, 14, 59),
    );
    Duration longestZone(DateTime _) => const Duration(hours: 12, minutes: 45);
    final loaded = CoinRatesLoaded('RUB', longest);
    final failed = CoinRatesError('RUB', message, snapshot: longest);
    const prices = ['99,999,999.99', '1,234,567.89', '45,678.90'];

    Future<void> pumpAt(
      WidgetTester tester,
      CoinRatesState state,
      double width,
      double height, {
      double textScale = 1,
    }) async {
      tester.view
        ..physicalSize = Size(width, height)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // A screen built afresh, so it reads [state] again.
      await tester.pumpWidget(const SizedBox());
      return pumpScreen(
        tester,
        state,
        theme: appTheme(Brightness.dark),
        screen: PriceScreen(gmtOffsetAt: longestZone),
      );
    }

    Rect barRect(WidgetTester tester) => tester.getRect(find.byType(BottomBar));
    Rect noticeRect(WidgetTester tester) =>
        tester.getRect(find.byType(ErrorNotice));
    Rect cardRect(WidgetTester tester, int i) =>
        tester.getRect(find.byType(CryptoCard).at(i));
    Finder inCard(int i, String text) => find.descendant(
      of: find.byType(CryptoCard).at(i),
      matching: find.text(text),
    );
    Finder onBar(Finder finder) =>
        find.descendant(of: find.byType(BottomBar), matching: finder);

    void expectNoScrolling(WidgetTester tester) {
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        expect(state.position.maxScrollExtent, 0);
      }
    }

    testWidgets('makes only the bar, the error and the panel of glass', (
      tester,
    ) async {
      await pumpAt(tester, loaded, 800, 600);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(onBar(find.byType(BackdropFilter)), findsOneWidget);

      await pumpAt(tester, failed, 800, 600);
      expect(find.byType(BackdropFilter), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(ErrorNotice),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );

      await tester.tap(currencyButton);
      await tester.pump();
      // The hidden error keeps its place but is not painted.
      expect(
        find.descendant(
          of: find.byType(CurrencyPanel),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
      expect(find.byType(GlassPanel), findsNWidgets(3));
    }, variant: windows);

    testWidgets('has no app bar and no app name in the window', (tester) async {
      await pumpAt(tester, loaded, 800, 600);

      expect(find.byType(AppBar), findsNothing);
      expect(find.textContaining('Coin Ticker'), findsNothing);
    }, variant: windows);

    testWidgets('shows the currency, the price time, Refresh and the progress '
        'bar on the bottom bar', (tester) async {
      await pumpAt(
        tester,
        CoinRatesLoading('RUB', snapshot: longest),
        800,
        600,
      );

      expect(onBar(currencyButton), findsOneWidget);
      expect(onBar(find.textContaining('Prices from')), findsOneWidget);
      expect(onBar(find.byTooltip('Refresh')), findsOneWidget);
      expect(onBar(find.byType(LinearProgressIndicator)), findsOneWidget);
      // The bar does not grow for it.
      expect(barRect(tester).height, 64);
      final progress = tester.getRect(find.byType(LinearProgressIndicator));
      expect(progress.bottom, barRect(tester).bottom);
      expect(progress.height, 3);
    }, variant: windows);

    for (final (width, gap) in [(1280.0, 44.0), (700.0, 12.0), (350.0, 12.0)]) {
      testWidgets(
        'floats the bar above the bottom edge, ${width.toInt()} wide',
        (tester) async {
          await pumpAt(tester, loaded, width, 600);

          final bar = barRect(tester);
          expect(bar.bottom, 600 - gap);
          expect(bar.center.dx, moreOrLessEquals(width / 2, epsilon: 0.5));
          if (width < 540) {
            expect(bar.left, 12);
            expect(bar.right, width - 12);
          } else {
            expect(bar.width, lessThan(width - 100));
          }
        },
        variant: windows,
      );
    }

    testWidgets('stays as wide as the window without prices when it is small', (
      tester,
    ) async {
      await pumpAt(tester, const CoinRatesLoading('RUB'), 350, 600);

      expect(barRect(tester).width, 350 - 24);
      expect(tester.getRect(currencyButton).left, lessThan(60));
      expect(
        tester.getRect(find.widgetWithIcon(IconButton, Icons.refresh)).right,
        greaterThan(290),
      );
    }, variant: windows);

    for (final (width, height, gap) in [
      (1280.0, 720.0, 12.0),
      (700.0, 600.0, 8.0),
      (350.0, 470.0, 8.0),
    ]) {
      testWidgets('shows the error above the bar with Retry, '
          '${width.toInt()} wide', (tester) async {
        await pumpAt(tester, failed, width, height);

        final notice = noticeRect(tester);
        expect(barRect(tester).top - notice.bottom, moreOrLessEquals(gap));
        expect(notice.height, greaterThanOrEqualTo(56));
        final retry = find.descendant(
          of: find.byType(ErrorNotice),
          matching: find.widgetWithText(TextButton, 'Retry'),
        );
        expect(retry, findsOneWidget);
        expect(tester.getSize(retry).height, 44);
        expect(find.text(message), findsOneWidget);
      }, variant: windows);
    }

    testWidgets('lightens Retry and turns its text light under the mouse', (
      tester,
    ) async {
      await pumpAt(tester, failed, 800, 600);
      final retry = find.descendant(
        of: find.byType(ErrorNotice),
        matching: find.byType(TextButton),
      );
      Color textColour() => tester
          .renderObject<RenderParagraph>(find.text('Retry'))
          .text
          .style!
          .color!;
      Color fill() => tester
          .widget<Material>(
            find.descendant(of: retry, matching: find.byType(Material)),
          )
          .color!;
      expect(textColour(), const Color(0xFF8BE9FD));
      expect(fill().a, moreOrLessEquals(0.08, epsilon: 0.005));

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(retry));
      await tester.pumpAndSettle();

      expect(textColour(), const Color(0xFFF8F8F2));
      expect(fill().a, moreOrLessEquals(0.12, epsilon: 0.005));
    }, variant: windows);

    testWidgets('announces an error to a screen reader, and not a failed auto '
        'refresh', (tester) async {
      final announced = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            final event = message! as Map<Object?, Object?>;
            if (event['type'] == 'announce') {
              final data = event['data']! as Map<Object?, Object?>;
              announced.add(data['message']! as String);
            }
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      final states = StreamController<CoinRatesState>();
      addTearDown(states.close);
      whenListen(
        cubit,
        states.stream,
        initialState: const CoinRatesLoading('RUB'),
      );
      await pumpScreen(tester, const CoinRatesLoading('RUB'));

      states.add(
        CoinRatesError('RUB', message, snapshot: longest, isSilent: true),
      );
      await tester.pump();
      expect(announced, isEmpty);

      states.add(CoinRatesLoading('RUB', snapshot: longest));
      await tester.pump();
      states.add(failed);
      await tester.pump();
      expect(announced, [message]);
    });

    for (final (width, height) in [
      (350.0, 470.0),
      (540.0, 470.0),
      (1160.0, 470.0),
      (1264.0, 681.0),
    ]) {
      testWidgets('covers no price, currency or bar with the error, '
          '${width.toInt()}x${height.toInt()}', (tester) async {
        await pumpAt(tester, loaded, width, height);
        final before = cardRect(tester, 0).height;

        await pumpAt(tester, failed, width, height);

        final notice = noticeRect(tester);
        for (var i = 0; i < 3; i++) {
          for (final text in [prices[i], 'RUB']) {
            expect(
              notice.overlaps(tester.getRect(inCard(i, text))),
              isFalse,
              reason: 'the error covers $text',
            );
          }
        }
        expect(notice.overlaps(barRect(tester)), isFalse);
        expectNoScrolling(tester);
        if (width == 350) {
          expect(before, moreOrLessEquals(102, epsilon: 1));
          expect(
            cardRect(tester, 0).height,
            moreOrLessEquals(80.7, epsilon: 1),
          );
        }
      }, variant: windows);
    }

    for (final (name, state) in [('without', loaded), ('with', failed)]) {
      testWidgets('keeps the currency clear of the bar in three columns, $name '
          'an error', (tester) async {
        await pumpAt(tester, state, 1634, 470, textScale: 1.5);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        if (state == failed) {
          // Under the gear's strip the cards no longer fit: scrolled to the
          // end, everything on them is read.
          expect(position.maxScrollExtent, greaterThan(0));
          position.jumpTo(position.maxScrollExtent);
          await tester.pump();
        } else {
          expectNoScrolling(tester);
        }

        final glassTop = state == failed
            ? noticeRect(tester).top
            : barRect(tester).top;
        for (var i = 0; i < 3; i++) {
          expect(
            glassTop - tester.getRect(inCard(i, 'RUB')).bottom,
            greaterThanOrEqualTo(8),
          );
        }
      }, variant: windows);
    }

    for (final (width, height, textScale, state) in [
      (2345.0, 470.0, 2.25, failed),
      (350.0, 470.0, 1.5, loaded),
      (350.0, 470.0, 1.5, failed),
      (350.0, 470.0, 2.25, loaded),
      (350.0, 470.0, 2.25, failed),
      (1280.0, 250.0, 1.0, loaded),
    ]) {
      testWidgets('scrolls until no card is behind the glass, '
          '${width.toInt()}x${height.toInt()} at $textScale '
          '${state == failed ? 'with' : 'without'} an error', (tester) async {
        await pumpAt(tester, state, width, height, textScale: textScale);

        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        expect(position.maxScrollExtent, greaterThan(0));
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();

        final glassTop = state == failed
            ? noticeRect(tester).top
            : barRect(tester).top;
        for (var i = 0; i < 3; i++) {
          expect(
            cardRect(tester, i).bottom,
            lessThanOrEqualTo(glassTop + 0.01),
          );
        }
      }, variant: windows);
    }

    // Both sides of the width where the bar gets two floors, and of the one
    // where the label goes on one line.
    for (final (width, textScale, lines, floors) in [
      (350.0, 1.0, 2, 1),
      (539.0, 1.0, 2, 1),
      (540.0, 1.0, 1, 1),
      (1160.0, 1.0, 1, 1),
      (369.0, 1.25, 2, 2),
      (370.0, 1.25, 2, 1),
      (617.0, 1.25, 2, 1),
      (618.0, 1.25, 1, 1),
      (350.0, 2.25, 2, 2),
      (607.0, 2.25, 2, 2),
      (608.0, 2.25, 2, 1),
      (927.0, 2.25, 2, 1),
      (928.0, 2.25, 1, 1),
    ]) {
      testWidgets('fits the longest label and both buttons on the bar, '
          '${width.toInt()} wide, text at $textScale', (tester) async {
        await pumpAt(tester, loaded, width, 681, textScale: textScale);

        final label = onBar(find.textContaining('Prices from'));
        final paragraph = tester.renderObject<RenderParagraph>(label);
        final painter = TextPainter(
          text: paragraph.text,
          textDirection: TextDirection.ltr,
          textScaler: paragraph.textScaler,
        )..layout(maxWidth: paragraph.size.width);
        addTearDown(painter.dispose);
        expect(painter.computeLineMetrics(), hasLength(lines));
        expect(paragraph.size.height, greaterThanOrEqualTo(painter.height));
        expect(paragraph.didExceedMaxLines, isFalse);

        final bar = barRect(tester);
        final labelRect = tester.getRect(label);
        final currency = tester.getRect(currencyButton);
        final refresh = tester.getRect(
          find.widgetWithIcon(IconButton, Icons.refresh),
        );
        for (final rect in [labelRect, currency, refresh]) {
          expect(bar.expandToInclude(rect), bar);
        }
        expect(refresh.size, const Size(48, 48));
        expect(currency.height, 48);
        expect(currency.center.dy, moreOrLessEquals(refresh.center.dy));
        if (floors == 2) {
          expect(labelRect.bottom, lessThanOrEqualTo(currency.top - 8));
        } else {
          expect(currency.right, lessThanOrEqualTo(labelRect.left));
          expect(labelRect.right, lessThanOrEqualTo(refresh.left));
        }
        if (width == 350 && textScale == 2.25) {
          expect(bar.height, moreOrLessEquals(144, epsilon: 1));
        }
      }, variant: windows);
    }
  });

  group('F13 keyboard', () {
    late StreamController<CoinRatesState> states;
    final error = CoinRatesError(
      'EUR',
      'No internet connection',
      snapshot: eurRates,
    );

    setUp(() {
      states = StreamController<CoinRatesState>();
      addTearDown(states.close);
    });

    Future<void> pumpWith(WidgetTester tester, CoinRatesState initial) {
      whenListen(cubit, states.stream, initialState: initial);
      return pumpScreen(tester, initial);
    }

    Future<void> emit(WidgetTester tester, CoinRatesState state) async {
      states.add(state);
      await tester.pump();
      await tester.pump();
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }

    /// Which control of the screen has the focus, `null` for none.
    String? focused() => _focusedControl();

    /// The controls in the order Tab reaches them when an error is shown.
    const tabs = ['gear', 'Retry', 'currency', 'Refresh'];

    Future<void> tabTo(WidgetTester tester, String control) async {
      for (var i = 0; i < tabs.length && focused() != control; i++) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(focused(), control);
    }

    const ring = BorderSide(color: Color(0xFF8BE9FD), width: 2, strokeAlign: 3);

    BorderSide currencyRing(WidgetTester tester) =>
        _sideOf(tester, currencyButton);

    testWidgets('tabs from the gear to Retry to the currency to Refresh', (
      tester,
    ) async {
      await pumpWith(tester, error);
      expect(focused(), isNull);

      for (final control in tabs) {
        await press(tester, LogicalKeyboardKey.tab);
        expect(focused(), control);
      }
    });

    for (final (control, after) in const [
      ('currency', 'currency'),
      ('Refresh', 'Refresh'),
      ('Retry', 'Refresh'),
    ]) {
      testWidgets('gives the focus back to $after when the load ends, from '
          '$control', (tester) async {
        await pumpWith(tester, error);
        await tabTo(tester, control);

        await emit(tester, const CoinRatesLoading('EUR'));
        expect(focused(), isNull);
        await emit(tester, CoinRatesLoading('EUR', snapshot: eurRates));
        await emit(tester, CoinRatesLoaded('EUR', eurRates));

        expect(focused(), after);
      });
    }

    testWidgets('leaves the focus alone when the user had none', (
      tester,
    ) async {
      await pumpWith(tester, CoinRatesLoaded('EUR', eurRates));

      await emit(
        tester,
        CoinRatesLoading('EUR', snapshot: eurRates, hasFreshPrices: true),
      );
      await emit(tester, CoinRatesLoaded('EUR', eurRates));

      expect(focused(), isNull);
    });

    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      for (final control in ['Retry', 'Refresh']) {
        testWidgets('presses $control with ${key.debugName}', (tester) async {
          await pumpWith(tester, error);
          await tabTo(tester, control);

          await press(tester, key);

          verify(() => cubit.fetchRates('EUR')).called(1);
        });
      }

      testWidgets('opens the currency panel with ${key.debugName}', (
        tester,
      ) async {
        await pumpWith(tester, error);
        await tabTo(tester, 'currency');

        await press(tester, key);
        await tester.pumpAndSettle();

        expect(currencyTile('GBP'), findsOneWidget);
      });
    }

    for (final (control, button) in [
      (
        'Retry',
        find.descendant(
          of: find.byType(ErrorNotice),
          matching: find.byType(TextButton),
        ),
      ),
      ('Refresh', find.widgetWithIcon(IconButton, Icons.refresh)),
    ]) {
      testWidgets('draws the focus ring on $control', (tester) async {
        await pumpWith(tester, error);
        expect(_sideOf(tester, button), isNot(ring));

        await tabTo(tester, control);
        await tester.pumpAndSettle();

        expect(_sideOf(tester, button), ring);
      });
    }

    testWidgets('draws the focus ring on the currency button', (tester) async {
      await pumpWith(tester, error);
      expect(currencyRing(tester), isNot(ring));

      await tabTo(tester, 'currency');

      expect(currencyRing(tester), ring);
    });

    /// A mouse click.
    Future<void> click(WidgetTester tester, Offset at) async {
      final mouse = await tester.startGesture(
        at,
        kind: PointerDeviceKind.mouse,
      );
      await mouse.up();
      await tester.pumpAndSettle();
    }

    Future<void> load(WidgetTester tester) async {
      await emit(tester, const CoinRatesLoading('EUR'));
      await emit(tester, CoinRatesLoaded('EUR', eurRates));
    }

    /// The focus is back on the currency button, which draws no ring.
    void expectFocusWithoutRing(WidgetTester tester) {
      expect(focused(), 'currency');
      expect(currencyRing(tester), isNot(ring));
    }

    testWidgets('gives the focus back without a ring after a pick with the '
        'mouse', (tester) async {
      await pumpWith(tester, error);

      await click(tester, tester.getCenter(currencyButton));
      await click(tester, tester.getCenter(currencyTile('GBP')));

      verify(() => cubit.fetchRates('GBP')).called(1);
      expectFocusWithoutRing(tester);
      await load(tester);
      expectFocusWithoutRing(tester);
    });

    testWidgets('gives the focus back without a ring after the panel is opened '
        'with the mouse and clicked away', (tester) async {
      await pumpWith(tester, error);

      await click(tester, tester.getCenter(currencyButton));
      expect(find.byType(CurrencyPanel), findsOneWidget);
      await click(tester, const Offset(5, 5));

      expect(find.byType(CurrencyPanel), findsNothing);
      expectFocusWithoutRing(tester);
      await load(tester);
      expectFocusWithoutRing(tester);
    });

    for (final (what, initial, dragOff) in [
      ('a press dragged off the button', error, true),
      ('a click on the locked button', const CoinRatesLoading('EUR'), false),
    ]) {
      testWidgets('keeps the ring after Esc following $what', (tester) async {
        await pumpWith(tester, initial);
        final mouse = await tester.startGesture(
          tester.getCenter(currencyButton),
          kind: PointerDeviceKind.mouse,
        );
        if (dragOff) await mouse.moveBy(const Offset(0, -300));
        await mouse.up();
        await tester.pump();
        expect(find.byType(CurrencyPanel), findsNothing);
        if (initial != error) await emit(tester, error);

        await tabTo(tester, 'currency');
        await press(tester, LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        await press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(focused(), 'currency');
        expect(currencyRing(tester), ring);
      });
    }

    testWidgets('gives the focus back to the currency after a pick with the '
        'keyboard', (tester) async {
      await pumpWith(tester, error);
      await tabTo(tester, 'currency');

      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await load(tester);

      expect(focused(), 'currency');
      expect(currencyRing(tester), ring);
    });

    testWidgets('takes the arrows and Enter in a panel opened with the mouse', (
      tester,
    ) async {
      await pumpWith(tester, error);
      final next = currenciesList[currenciesList.indexOf('EUR') + 1];

      await click(tester, tester.getCenter(currencyButton));
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      verify(() => cubit.fetchRates(next)).called(1);
      expect(focused(), 'currency');
      expect(currencyRing(tester), ring);
    });

    testWidgets('draws the ring on the currency button after the keyboard, not '
        'after the mouse', (tester) async {
      await pumpWith(tester, error);

      await click(tester, tester.getCenter(currencyButton));
      await click(tester, const Offset(5, 5));
      expectFocusWithoutRing(tester);
      // An auto refresh takes the focus and gives it back.
      await load(tester);
      expectFocusWithoutRing(tester);

      // Alt+Tab is not a way of using the screen.
      await press(tester, LogicalKeyboardKey.altLeft);
      expect(currencyRing(tester), isNot(ring));

      await click(tester, tester.getCenter(currencyButton));
      await press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(focused(), 'currency');
      expect(currencyRing(tester), ring);
      await load(tester);
      expect(focused(), 'currency');
      expect(currencyRing(tester), ring);
    });
  });

  group('F13 currency panel', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);
    const message = 'Too many requests, try again in a minute';
    final loaded = CoinRatesLoaded('EUR', eurRates);
    final failed = CoinRatesError('EUR', message, snapshot: eurRates);
    final refreshing = CoinRatesLoading(
      'EUR',
      snapshot: eurRates,
      hasFreshPrices: true,
    );
    late StreamController<CoinRatesState> states;

    setUpAll(loadSegoeUi);

    setUp(() {
      states = StreamController<CoinRatesState>();
      addTearDown(states.close);
    });

    Future<void> pumpAt(
      WidgetTester tester,
      CoinRatesState state, {
      double width = 1264,
      double height = 681,
      double textScale = 1,
    }) async {
      tester.view
        ..physicalSize = Size(width, height)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      whenListen(cubit, states.stream, initialState: state);
      await pumpScreen(tester, state, theme: appTheme(Brightness.dark));
    }

    Future<void> emit(WidgetTester tester, CoinRatesState state) async {
      states.add(state);
      await tester.pump();
      await tester.pump();
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }

    Future<void> open(WidgetTester tester) async {
      await tester.tap(currencyButton);
      await tester.pumpAndSettle();
    }

    Future<void> tabTo(WidgetTester tester, String control) async {
      for (var i = 0; i < 4 && _focusedControl() != control; i++) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(_focusedControl(), control);
    }

    Rect barRect(WidgetTester tester) => tester.getRect(find.byType(BottomBar));
    Rect panelRect(WidgetTester tester) =>
        tester.getRect(find.byType(CurrencyPanel));
    List<Rect> cardRects(WidgetTester tester) => [
      for (var i = 0; i < 3; i++) tester.getRect(find.byType(CryptoCard).at(i)),
    ];
    bool errorIsPainted(WidgetTester tester) => tester
        .widget<Visibility>(
          find
              .ancestor(
                of: find.byType(ErrorNotice),
                matching: find.byType(Visibility),
              )
              .first,
        )
        .visible;

    for (final (width, height, textScale, gap, panelWidth) in [
      (350.0, 470.0, 1.0, 8.0, 326.0),
      (540.0, 681.0, 1.0, 8.0, 524.0),
      (1264.0, 681.0, 1.0, 12.0, 524.0),
      (350.0, 470.0, 2.25, 8.0, 326.0),
    ]) {
      for (final (name, state) in [('without', loaded), ('with', failed)]) {
        testWidgets('opens the panel above the bar without moving a card, '
            '${width.toInt()} wide at $textScale $name an error', (
          tester,
        ) async {
          await pumpAt(
            tester,
            state,
            width: width,
            height: height,
            textScale: textScale,
          );
          final cards = cardRects(tester);
          final bar = barRect(tester);

          await open(tester);

          final panel = panelRect(tester);
          expect(cardRects(tester), cards);
          expect(barRect(tester), bar);
          expect(bar.top - panel.bottom, moreOrLessEquals(gap));
          expect(panel.width, panelWidth);
          expect(panel.center.dx, moreOrLessEquals(width / 2, epsilon: 0.5));
          final window = Offset.zero & Size(width, height);
          expect(window.intersect(panel), panel);
          for (final code in currenciesList) {
            expect(currencyTile(code).hitTestable(), findsOneWidget);
          }
        }, variant: windows);
      }
    }

    testWidgets('takes the place of the error and gives it back', (
      tester,
    ) async {
      await pumpAt(tester, failed);
      expect(errorIsPainted(tester), isTrue);

      await open(tester);
      expect(errorIsPainted(tester), isFalse);
      expect(find.text('Retry').hitTestable(), findsNothing);

      await press(tester, LogicalKeyboardKey.escape);
      expect(errorIsPainted(tester), isTrue);
      expect(find.text('Retry').hitTestable(), findsOneWidget);
    }, variant: windows);

    for (final (name, state) in [
      ('with prices', loaded),
      ('with an error', failed),
    ]) {
      testWidgets('lets a screen reader reach all 21 currencies, $name', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(tester, state);
        await open(tester);

        // Windows drops every update of a panel that is not in this tree.
        expect(_reachableLabels(tester), containsAll(currenciesList));

        await emit(tester, refreshing);
        expect(_reachableLabels(tester), containsAll(currenciesList));

        await press(tester, LogicalKeyboardKey.escape);
        expect(_reachableLabels(tester), isNot(contains('USD')));
        semantics.dispose();
      }, variant: windows);
    }

    testWidgets('hides the error under the panel from a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, failed);
      expect(_reachableLabels(tester), contains('Retry'));

      await open(tester);
      expect(_reachableLabels(tester), isNot(contains('Retry')));

      await press(tester, LogicalKeyboardKey.escape);
      expect(_reachableLabels(tester), contains('Retry'));
      semantics.dispose();
    }, variant: windows);

    testWidgets('closes when a screen reader presses the button again', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, loaded);
      await open(tester);

      // A screen reader presses the button itself, not what lies over it.
      tester.semantics.tap(find.semantics.byLabel('Currency EUR'));
      await tester.pumpAndSettle();

      expect(find.byType(CurrencyPanel), findsNothing);
      verifyNever(() => cubit.fetchRates(any()));
      semantics.dispose();
    }, variant: windows);

    testWidgets('follows the bar when the window is resized', (tester) async {
      await pumpAt(tester, loaded);
      await open(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(_focusedText(), 'GBP');

      tester.view.physicalSize = const Size(350, 470);
      await tester.pumpAndSettle();

      expect(barRect(tester).top - panelRect(tester).bottom, 8);
      expect(panelRect(tester).width, 326);
      expect(_focusedText(), 'GBP');
    }, variant: windows);

    for (final (how, close) in <(String, Future<void> Function(WidgetTester))>[
      ('a click on the background', (t) => t.tapAt(const Offset(5, 5))),
      (
        'a right click on the background',
        (t) => t.tapAt(const Offset(5, 5), buttons: kSecondaryButton),
      ),
      (
        'a middle click on the background',
        (t) => t.tapAt(const Offset(5, 5), buttons: kTertiaryButton),
      ),
      (
        'a click on Refresh',
        (t) => t.tapAt(
          t.getCenter(find.widgetWithIcon(IconButton, Icons.refresh)),
        ),
      ),
      (
        'a click on the time label',
        (t) => t.tapAt(t.getCenter(find.textContaining('Prices from'))),
      ),
      (
        'a second click on the button',
        (t) => t.tapAt(t.getCenter(currencyButton)),
      ),
      ('Esc', (t) => t.sendKeyEvent(LogicalKeyboardKey.escape)),
    ]) {
      testWidgets('closes on $how, loads nothing and focuses the currency '
          'button', (tester) async {
        await pumpAt(tester, loaded);
        expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
        await open(tester);
        expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

        await close(tester);
        await tester.pumpAndSettle();

        expect(find.byType(CurrencyPanel), findsNothing);
        expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
        expect(_focusedControl(), 'currency');
        verifyNever(() => cubit.fetchRates(any()));
      }, variant: windows);
    }

    testWidgets('stays open on a click between two currencies', (tester) async {
      await pumpAt(tester, loaded);
      await open(tester);
      final first = tester.getRect(currencyTile('AUD'));
      final second = tester.getRect(currencyTile('BRL'));

      await tester.tapAt(
        Offset((first.center.dx + second.center.dx) / 2, first.center.dy),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CurrencyPanel), findsOneWidget);
      verifyNever(() => cubit.fetchRates(any()));
    }, variant: windows);

    for (final code in ['GBP', 'EUR']) {
      testWidgets('closes and loads the picked currency $code, EUR being the '
          'current one', (tester) async {
        await pumpAt(tester, loaded);

        await pickCurrency(tester, code);

        expect(find.byType(CurrencyPanel), findsNothing);
        verify(() => cubit.fetchRates(code)).called(1);
      }, variant: windows);
    }

    testWidgets('keeps the panel and its focus when an auto refresh starts and '
        'ends', (tester) async {
      await pumpAt(tester, loaded);
      await open(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);

      await emit(tester, refreshing);
      expect(find.byType(CurrencyPanel), findsOneWidget);
      expect(_focusedText(), 'GBP');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(CurrencyPanel), findsOneWidget);
      verifyNever(() => cubit.fetchRates(any()));

      await emit(tester, loaded);
      expect(find.byType(CurrencyPanel), findsOneWidget);
      expect(_focusedText(), 'GBP');
      await press(tester, LogicalKeyboardKey.enter);
      verify(() => cubit.fetchRates('GBP')).called(1);
    }, variant: windows);

    testWidgets('gives the focus to the currency button after the panel is '
        'closed during a load', (tester) async {
      await pumpAt(tester, loaded);
      await open(tester);
      await emit(tester, refreshing);

      // The progress bar never settles.
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(CurrencyPanel), findsNothing);
      await emit(tester, loaded);

      expect(_focusedControl(), 'currency');
    }, variant: windows);

    /// The Windows engine reports both when the window loses or gets back the
    /// focus.
    Future<void> setWindowFocus(
      WidgetTester tester, {
      required bool focused,
    }) async {
      tester.binding.handleViewFocusChanged(
        ui.ViewFocusEvent(
          viewId: tester.view.viewId,
          state: focused
              ? ui.ViewFocusState.focused
              : ui.ViewFocusState.unfocused,
          direction: ui.ViewFocusDirection.undefined,
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(
        focused ? AppLifecycleState.resumed : AppLifecycleState.inactive,
      );
      await tester.pump();
    }

    for (final control in ['currency', 'Refresh']) {
      testWidgets('gives the focus back when the user returns to the window '
          'during a load, $control', (tester) async {
        await pumpAt(tester, loaded);
        await tabTo(tester, control);

        await setWindowFocus(tester, focused: false);
        await emit(tester, refreshing);
        await setWindowFocus(tester, focused: true);
        await emit(tester, loaded);

        expect(_focusedControl(), control);
      }, variant: windows);
    }

    testWidgets('does not take the focus while the window is in the '
        'background', (tester) async {
      await pumpAt(tester, loaded);
      await tabTo(tester, 'currency');

      await setWindowFocus(tester, focused: false);
      await emit(tester, refreshing);
      await emit(tester, loaded);

      expect(_focusedControl(), isNull);
      await setWindowFocus(tester, focused: true);
      expect(_focusedControl(), 'currency');
    }, variant: windows);

    Future<void> shiftTab(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(tester, LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    }

    /// Flutter remembers the controls focused before; here [control] is
    /// reached backwards, so another one is behind it.
    Future<void> tabBackTo(WidgetTester tester, String control) async {
      await tabTo(tester, 'Refresh');
      for (var i = 0; i < 2 && _focusedControl() != control; i++) {
        await shiftTab(tester);
      }
      expect(_focusedControl(), control);
    }

    /// As the real Cubit does: Loading again when the saved prices arrive.
    Future<void> load(WidgetTester tester) async {
      await emit(tester, const CoinRatesLoading('EUR'));
      await emit(tester, refreshing);
    }

    for (final (control, state, after) in [
      ('currency', loaded, 'currency'),
      ('currency', failed, 'currency'),
      ('Retry', failed, 'Refresh'),
    ]) {
      testWidgets('gives the focus to $after after a load, from $control '
          'reached backwards, ${state.runtimeType}', (tester) async {
        await pumpAt(tester, state);
        await tabBackTo(tester, control);

        await load(tester);
        await emit(tester, loaded);

        expect(_focusedControl(), after);
      }, variant: windows);
    }

    for (final returnsDuringLoad in [true, false]) {
      testWidgets('gives the focus back to the currency reached backwards when '
          'the user returns ${returnsDuringLoad ? 'during' : 'after'} a load '
          'started in the background', (tester) async {
        await pumpAt(tester, loaded);
        await tabBackTo(tester, 'currency');

        await setWindowFocus(tester, focused: false);
        await load(tester);
        if (returnsDuringLoad) await setWindowFocus(tester, focused: true);
        await emit(tester, loaded);
        if (!returnsDuringLoad) await setWindowFocus(tester, focused: true);

        expect(_focusedControl(), 'currency');
      }, variant: windows);
    }

    testWidgets('gives the focus to the currency button after a panel opened '
        'by keyboard is closed during a load', (tester) async {
      await pumpAt(tester, loaded);
      await tabBackTo(tester, 'currency');
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await load(tester);

      await press(tester, LogicalKeyboardKey.escape);
      await emit(tester, loaded);

      expect(_focusedControl(), 'currency');
    }, variant: windows);

    testWidgets('loads nothing on a pick made before the locked tiles are '
        'drawn', (tester) async {
      await pumpAt(tester, loaded);
      await open(tester);

      when(() => cubit.state).thenReturn(refreshing);
      await tester.tap(currencyTile('GBP'));
      await tester.pump();

      expect(find.byType(CurrencyPanel), findsOneWidget);
      verifyNever(() => cubit.fetchRates(any()));
    }, variant: windows);

    /// The colours of the bar, without the arrow of its button, which turns
    /// when the panel opens. Its corners are not part of it.
    Future<List<int>> barPixels(WidgetTester tester) async {
      final bar = barRect(tester);
      final shape = RRect.fromRectAndRadius(
        bar,
        const Radius.circular(32),
      ).deflate(1);
      final arrow = tester.getRect(
        find.descendant(of: currencyButton, matching: find.byType(Icon)),
      );
      final pixels = await _screenPixels(tester);
      bool isCompared(Offset at) =>
          shape.contains(at) && !arrow.inflate(1).contains(at);
      return [
        for (var y = bar.top.floor(); y < bar.bottom.ceil(); y++)
          for (var x = bar.left.floor(); x < bar.right.ceil(); x++)
            if (isCompared(Offset(x + 0.5, y + 0.5)))
              pixels.getUint32((y * 1264 + x) * 4),
      ];
    }

    testWidgets('keeps the shadow of the panel off the bar', (tester) async {
      debugDisableShadows = false;
      try {
        await pumpAt(tester, loaded);
        final closed = await barPixels(tester);

        await open(tester);

        expect(await barPixels(tester), closed);
      } finally {
        debugDisableShadows = true;
      }
    }, variant: windows);

    testWidgets('keeps the shadow of the panel off a bar that grows under the '
        'open panel', (tester) async {
      debugDisableShadows = false;
      try {
        // No prices yet: the bar gets wider when the time label shows up.
        await pumpAt(tester, const CoinRatesError('EUR', message));
        await open(tester);
        final narrow = barRect(tester);
        await emit(tester, const CoinRatesLoading('EUR'));
        await emit(tester, loaded);
        // The progress bar is gone, so the screen settles again.
        await tester.pumpAndSettle();
        expect(barRect(tester).width, greaterThan(narrow.width));
        final whileOpen = await barPixels(tester);

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        expect(await barPixels(tester), whileOpen);
      } finally {
        debugDisableShadows = true;
      }
    }, variant: windows);
  });
  group('F16 settings on the price screen', () {
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);
    const message = 'Too many requests, try again in a minute';
    final loaded = CoinRatesLoaded('EUR', eurRates);
    final failed = CoinRatesError('EUR', message, snapshot: eurRates);
    late StreamController<CoinRatesState> states;

    setUpAll(loadSegoeUi);

    setUp(() {
      states = StreamController<CoinRatesState>();
      addTearDown(states.close);
    });

    Future<void> pumpAt(
      WidgetTester tester,
      CoinRatesState state, {
      double width = 540,
      double height = 470,
      double textScale = 1,
      PriceScreen? screen,
    }) async {
      tester.view
        ..physicalSize = Size(width, height)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      whenListen(cubit, states.stream, initialState: state);
      // A screen built afresh, with no panel left open.
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(
        tester,
        state,
        theme: appTheme(Brightness.dark),
        screen: screen,
      );
    }

    Future<void> emit(WidgetTester tester, CoinRatesState state) async {
      states.add(state);
      await tester.pump();
      await tester.pump();
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }

    final anyPanel = find.byWidgetPredicate(
      (w) => w is SettingsPanel || w is ConsoleLevelPanel,
    );

    void expectNoScrolling(WidgetTester tester) {
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        expect(state.position.maxScrollExtent, 0);
      }
    }

    for (final (width, height, margin, cardsTop) in const [
      (350.0, 470.0, 12.0, 64.0),
      (540.0, 470.0, 12.0, 64.0),
      (1280.0, 720.0, 20.0, 76.0),
    ]) {
      final size = '${width.toInt()}x${height.toInt()}';

      for (final (what, state) in [('prices', loaded), ('an error', failed)]) {
        testWidgets('keeps the gear, the cards, the bar and the error apart '
            'and in the window, $size with $what', (tester) async {
          await pumpAt(tester, state, width: width, height: height);

          final gear = tester.getRect(settingsButton);
          expect(gear.size, const Size.square(44));
          expect(gear.top, margin);
          expect(gear.right, width - margin);
          expect(tester.getRect(find.byType(CryptoCard).first).top, cardsTop);
          final rects = [
            gear,
            for (var i = 0; i < 3; i++)
              tester.getRect(find.byType(CryptoCard).at(i)),
            tester.getRect(find.byType(BottomBar)),
            if (state == failed) tester.getRect(find.byType(ErrorNotice)),
          ];
          final window = Offset.zero & Size(width, height);
          for (final rect in rects) {
            expect(window.intersect(rect), rect);
          }
          // In three columns the cards run under the bar on purpose.
          final apart = width < 1280 ? rects : rects.take(4).toList();
          for (var i = 0; i < apart.length; i++) {
            for (var j = i + 1; j < apart.length; j++) {
              expect(apart[i].overlaps(apart[j]), isFalse, reason: '$i, $j');
            }
          }
          expectNoScrolling(tester);
        }, variant: windows);

        testWidgets('opens both panels whole in the middle of the window, '
            '$size with $what', (tester) async {
          await pumpAt(tester, state, width: width, height: height);

          for (final open in [openSettings, pressConsoleShortcut]) {
            await open(tester);

            final glass = tester.getRect(
              find.descendant(of: anyPanel, matching: find.byType(GlassPanel)),
            );
            expect(glass.center, Offset(width / 2, height / 2));
            expect(glass.width, min(524, width - 24));
            expect(glass.height, lessThanOrEqualTo(height - 24));
            expectNoScrolling(tester);
          }
          // The console panel replaced the settings.
          expect(anyPanel, findsOneWidget);
          expect(consoleLevelPanel, findsOneWidget);
        }, variant: windows);
      }
    }

    for (final textScale in [1.5, 2.25]) {
      testWidgets('keeps the panel within the window at $textScale, scrolling '
          'to its end', (tester) async {
        await pumpAt(tester, failed, width: 350, textScale: textScale);

        await openSettings(tester);
        await tester.ensureVisible(openFolderButton);
        await tester.pump();

        expect(openFolderButton.hitTestable(), findsOneWidget);
        final glass = tester.getRect(
          find.descendant(of: settingsPanel, matching: find.byType(GlassPanel)),
        );
        expect(glass.top, greaterThanOrEqualTo(12));
        expect(glass.bottom, lessThanOrEqualTo(470 - 12));
      }, variant: windows);
    }

    for (final (what, state) in const [
      ('loading', CoinRatesLoading('EUR')),
      ('failed with no prices', CoinRatesError('EUR', message)),
    ]) {
      testWidgets('opens the settings while $what', (tester) async {
        await pumpAt(tester, state);

        await openSettings(tester);

        expect(settingsPanel, findsOneWidget);
        verify(() => settings.readLogSize()).called(1);
        verifyNever(() => cubit.restartAutoRefresh());
        verifyNever(() => cubit.fetchRates(any()));
      }, variant: windows);
    }

    testWidgets('keeps the gear pinned over content that scrolls', (
      tester,
    ) async {
      await pumpAt(tester, failed, width: 350, textScale: 2.25);
      final before = tester.getRect(settingsButton);
      final position = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .first
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();

      expect(position.pixels, greaterThan(0));
      expect(tester.getRect(settingsButton), before);
      await openSettings(tester);
      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    for (final (how, close) in <(String, Future<void> Function(WidgetTester))>[
      ('the close button', (t) => t.tap(find.byTooltip('Close'))),
      ('Esc', (t) => t.sendKeyEvent(LogicalKeyboardKey.escape)),
      ('a click outside', (t) => t.tapAt(const Offset(2, 300))),
      (
        'a right click outside',
        (t) => t.tapAt(const Offset(2, 300), buttons: kSecondaryButton),
      ),
      (
        'a middle click outside',
        (t) => t.tapAt(const Offset(2, 300), buttons: kTertiaryButton),
      ),
      (
        'a click on Refresh',
        (t) => t.tapAt(
          t.getCenter(find.widgetWithIcon(IconButton, Icons.refresh)),
        ),
      ),
      ('a click on Retry', (t) => t.tapAt(t.getCenter(find.text('Retry')))),
      ('a click on the gear', (t) => t.tapAt(t.getCenter(settingsButton))),
    ]) {
      testWidgets('only closes on $how, and focuses the gear', (tester) async {
        // Wide enough for the panel to leave the buttons of the screen free.
        await pumpAt(tester, failed, width: 1280, height: 900);

        for (final open in [openSettings, pressConsoleShortcut]) {
          await open(tester);
          await close(tester);
          await tester.pump();

          expect(anyPanel, findsNothing);
          expect(_focusedControl(), 'gear');
        }
        verifyNever(() => cubit.fetchRates(any()));
      }, variant: windows);
    }

    testWidgets('keeps the panel and its focus through a load, its error and '
        'its prices', (tester) async {
      await pumpAt(tester, failed);
      for (var i = 0; i < 4; i++) {
        await press(tester, LogicalKeyboardKey.tab);
        if (_focusedControl() == 'Refresh') break;
      }
      await openSettings(tester);
      await tabTo(tester, levelSegment('Info'));

      for (final state in [
        const CoinRatesLoading('EUR'),
        const CoinRatesError('EUR', message),
        const CoinRatesLoading('EUR'),
        loaded,
      ]) {
        await emit(tester, state);

        expect(settingsPanel, findsOneWidget);
        expect(holdsFocus(tester, levelSegment('Info')), isTrue);
      }
    }, variant: windows);

    testWidgets('leaves the focus on the gear when the user tabs to it during '
        'a load', (tester) async {
      await pumpAt(tester, loaded);
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.tab);
      expect(_focusedControl(), 'currency');

      await emit(tester, const CoinRatesLoading('EUR'));
      await press(tester, LogicalKeyboardKey.tab);
      expect(_focusedControl(), 'gear');
      await emit(tester, loaded);

      expect(_focusedControl(), 'gear');
    }, variant: windows);

    testWidgets('leaves the focus on the gear when a panel is closed after the '
        'load that took it from Refresh', (tester) async {
      await pumpAt(tester, loaded);
      for (var i = 0; i < 3; i++) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(_focusedControl(), 'Refresh');

      await emit(tester, const CoinRatesLoading('EUR'));
      await openSettings(tester);
      await press(tester, LogicalKeyboardKey.escape);
      await emit(tester, loaded);

      expect(_focusedControl(), 'gear');
    }, variant: windows);

    testWidgets('gives the focus back to the currency button after Tab in its '
        'panel and a close during a load', (tester) async {
      await pumpAt(tester, loaded);
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(CurrencyPanel), findsOneWidget);

      await emit(tester, const CoinRatesLoading('EUR'));
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.escape);
      await emit(tester, loaded);

      expect(_focusedControl(), 'currency');
    }, variant: windows);

    testWidgets(
      'gives the focus back to the currency button when Tab is let go '
      'after the panel is closed',
      (tester) async {
        await pumpAt(tester, loaded);
        await press(tester, LogicalKeyboardKey.tab);
        await press(tester, LogicalKeyboardKey.tab);
        await press(tester, LogicalKeyboardKey.enter);
        expect(find.byType(CurrencyPanel), findsOneWidget);

        await emit(tester, const CoinRatesLoading('EUR'));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await press(tester, LogicalKeyboardKey.escape);
        expect(find.byType(CurrencyPanel), findsNothing);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await emit(tester, loaded);

        expect(_focusedControl(), 'currency');
      },
      variant: windows,
    );

    for (final arrow in [
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
    ]) {
      testWidgets('leaves the focus where ${arrow.debugName} took it during a '
          'load', (tester) async {
        await pumpAt(tester, loaded);
        for (var i = 0; i < 3; i++) {
          await press(tester, LogicalKeyboardKey.tab);
        }
        expect(_focusedControl(), 'Refresh');
        await press(tester, LogicalKeyboardKey.enter);

        await emit(tester, const CoinRatesLoading('EUR'));
        await press(tester, arrow);
        expect(_focusedControl(), 'gear');
        await emit(tester, loaded);

        expect(_focusedControl(), 'gear');
      }, variant: windows);
    }

    for (final (panel, open) in [
      ('the settings', openSettings),
      ('the console panel', pressConsoleShortcut),
    ]) {
      for (final key in [
        LogicalKeyboardKey.tab,
        LogicalKeyboardKey.arrowDown,
      ]) {
        testWidgets('keeps the focus on the gear after ${key.debugName} in '
            '$panel and a close during a load', (tester) async {
          await pumpAt(tester, loaded);
          for (var i = 0; i < 3; i++) {
            await press(tester, LogicalKeyboardKey.tab);
          }
          await emit(tester, const CoinRatesLoading('EUR'));

          await open(tester);
          await press(tester, key);
          await press(tester, LogicalKeyboardKey.escape);
          expect(_focusedControl(), 'gear');
          // The saved prices arrive, then the new ones.
          await emit(tester, CoinRatesLoading('EUR', snapshot: eurRates));
          await emit(tester, loaded);

          expect(_focusedControl(), 'gear');
        }, variant: windows);
      }
    }

    testWidgets('opens and closes the console panel with Ctrl+Shift+L', (
      tester,
    ) async {
      await pumpAt(tester, loaded);

      await pressConsoleShortcut(tester);
      expect(consoleLevelPanel, findsOneWidget);
      expect(holdsFocus(tester, find.byTooltip('Close')), isTrue);

      await pressConsoleShortcut(tester);
      expect(consoleLevelPanel, findsNothing);
      expect(_focusedControl(), 'gear');
      verifyNever(() => cubit.restartAutoRefresh());
    }, variant: windows);

    testWidgets('does not flicker while Ctrl+Shift+L is held', (tester) async {
      await pumpAt(tester, loaded);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyL);
      await tester.pump();

      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyL);
      await tester.pump();

      expect(consoleLevelPanel, findsOneWidget);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    }, variant: windows);

    testWidgets('does nothing on Ctrl+Shift+L without a console', (
      tester,
    ) async {
      await pumpAt(tester, loaded, screen: const PriceScreen());

      await pressConsoleShortcut(tester);

      expect(anyPanel, findsNothing);
    }, variant: windows);

    testWidgets('does nothing on Ctrl+Alt+Shift+L, which AltGr sends', (
      tester,
    ) async {
      await pumpAt(tester, loaded);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await pressConsoleShortcut(tester);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);

      expect(anyPanel, findsNothing);
    }, variant: windows);

    for (final key in [
      LogicalKeyboardKey.pageDown,
      LogicalKeyboardKey.pageUp,
    ]) {
      testWidgets(
        'scrolls the panel with ${key.debugName} and shows the ring',
        (tester) async {
          await pumpAt(tester, loaded, width: 350, textScale: 2.25);
          // With the mouse, so no ring yet.
          final mouse = await tester.startGesture(
            tester.getCenter(settingsButton),
            kind: PointerDeviceKind.mouse,
          );
          await mouse.up();
          await tester.pumpAndSettle();
          final position = tester
              .state<ScrollableState>(
                find.descendant(
                  of: settingsPanel,
                  matching: find.byType(Scrollable),
                ),
              )
              .position;
          final isDown = key == LogicalKeyboardKey.pageDown;
          if (!isDown) {
            position.jumpTo(position.maxScrollExtent);
            await tester.pump();
          }
          final before = position.pixels;
          BorderSide closeSide() =>
              _sideOf(tester, find.widgetWithIcon(IconButton, Icons.close));
          const ring = Color(0xFF8BE9FD);
          expect(closeSide().color, isNot(ring));

          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();

          expect(
            position.pixels,
            isDown ? greaterThan(before) : lessThan(before),
          );
          expect(closeSide().color, ring);
        },
        variant: windows,
      );
    }

    testWidgets('replaces the currency panel with the console panel', (
      tester,
    ) async {
      await pumpAt(tester, loaded);
      await tester.tap(currencyButton);
      await tester.pump();

      await pressConsoleShortcut(tester);

      expect(find.byType(CurrencyPanel), findsNothing);
      expect(consoleLevelPanel, findsOneWidget);
      expect(holdsFocus(tester, find.byTooltip('Close')), isTrue);
    }, variant: windows);

    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      testWidgets('opens from the gear with ${key.debugName}, stays open '
          'while the key is held, and gives the focus back', (tester) async {
        await pumpAt(tester, loaded);
        await press(tester, LogicalKeyboardKey.tab);
        expect(_focusedControl(), 'gear');

        await tester.sendKeyDownEvent(key);
        await tester.pump();
        await tester.sendKeyRepeatEvent(key);
        await tester.pump();
        expect(settingsPanel, findsOneWidget);
        await tester.sendKeyUpEvent(key);

        await tester.sendKeyDownEvent(key);
        await tester.pump();
        await tester.sendKeyRepeatEvent(key);
        await tester.pump();
        await tester.sendKeyUpEvent(key);

        expect(settingsPanel, findsNothing);
        expect(_focusedControl(), 'gear');
      }, variant: windows);
    }

    Iterable<Border> rings(WidgetTester tester) => [
      for (final box in tester.widgetList<DecoratedBox>(
        find.descendant(of: anyPanel, matching: find.byType(DecoratedBox)),
      ))
        if (box.decoration case BoxDecoration(
          border: final Border border,
        ) when border.top.color == const Color(0xFF8BE9FD))
          border,
    ];

    testWidgets('draws the ring in a panel after the keyboard, not after the '
        'mouse', (tester) async {
      await pumpAt(tester, loaded);
      final mouse = await tester.startGesture(
        tester.getCenter(settingsButton),
        kind: PointerDeviceKind.mouse,
      );
      await mouse.up();
      await tester.pumpAndSettle();
      BorderSide closeSide() =>
          _sideOf(tester, find.widgetWithIcon(IconButton, Icons.close));
      const ring = Color(0xFF8BE9FD);
      expect(closeSide().color, isNot(ring));
      await press(tester, LogicalKeyboardKey.escape);
      await press(tester, LogicalKeyboardKey.tab);

      await pressConsoleShortcut(tester);
      await tester.pumpAndSettle();
      expect(closeSide().color, ring);

      await tabTo(tester, levelSegment('Info'));
      await tester.pumpAndSettle();
      expect(rings(tester), hasLength(1));
    }, variant: windows);

    testWidgets('puts the panel out of reach of nothing but itself for a '
        'screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, failed);
      expect(_reachableLabels(tester), contains(message));

      await openSettings(tester);

      final labels = _reachableLabels(tester);
      expect(labels, containsAll(['Settings', 'Log level', 'Debug', 'Close']));
      expect(labels, isNot(contains(message)));
      expect(labels, isNot(contains('Retry')));
      expect(labels.join(' '), isNot(contains('Bitcoin')));
      handle.dispose();
    }, variant: windows);

    testWidgets('names the gear for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, loaded);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Settings')),
        isSemantics(label: 'Settings', isButton: true),
      );
      expect(find.byTooltip('Settings'), findsOneWidget);
      handle.dispose();
    }, variant: windows);
  });
}

/// Which control of the screen has the focus, `null` for none.
String? _focusedControl() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return null;
  if (context.findAncestorWidgetOfExactType<SettingsButton>() != null) {
    return 'gear';
  }
  if (context.findAncestorWidgetOfExactType<IconButton>() != null) {
    return 'Refresh';
  }
  if (context.findAncestorWidgetOfExactType<TextButton>() == null) return null;
  return context.findAncestorWidgetOfExactType<ErrorNotice>() != null
      ? 'Retry'
      : 'currency';
}

/// The text under the node that has the focus, such as the code of a tile.
String? _focusedText() {
  String? found;
  void visit(Element element) {
    if (element.widget case Text(:final data?)) found = data;
    element.visitChildren(visit);
  }

  FocusManager.instance.primaryFocus?.context?.visitChildElements(visit);
  return found;
}

/// The border that [button] draws around its shape.
BorderSide _sideOf(WidgetTester tester, Finder button) =>
    (tester
                .widget<Material>(
                  find.descendant(of: button, matching: find.byType(Material)),
                )
                .shape!
            as OutlinedBorder)
        .side;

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
