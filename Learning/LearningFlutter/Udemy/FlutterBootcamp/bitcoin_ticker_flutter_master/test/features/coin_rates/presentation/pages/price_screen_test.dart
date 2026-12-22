import 'dart:async';

import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRatesCubit extends MockCubit<CoinRatesState>
    implements CoinRatesCubit {}

void main() {
  late MockCoinRatesCubit cubit;

  const eurRates = [
    CoinRate(crypto: 'BTC', currency: 'EUR', rate: 40000),
    CoinRate(crypto: 'ETH', currency: 'EUR', rate: 1200),
    CoinRate(crypto: 'LTC', currency: 'EUR', rate: 35),
  ];

  setUp(() {
    cubit = MockCoinRatesCubit();
    when(() => cubit.fetchRates(any())).thenAnswer((_) async {});
  });

  Future<void> pumpScreen(WidgetTester tester, CoinRatesState state) {
    when(() => cubit.state).thenReturn(state);
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<CoinRatesCubit>.value(
          value: cubit,
          child: const PriceScreen(),
        ),
      ),
    );
  }

  testWidgets('shows each rate as a formatted price', (tester) async {
    await pumpScreen(tester, const CoinRatesLoaded('EUR', eurRates));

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
    await pumpScreen(tester, const CoinRatesLoaded('EUR', eurRates));

    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('refetches the selected currency from the Refresh button', (
    tester,
  ) async {
    await pumpScreen(tester, const CoinRatesLoaded('EUR', eurRates));

    await tester.tap(find.byTooltip('Refresh'));

    verify(() => cubit.fetchRates('EUR')).called(1);
  });

  testWidgets('disables the Refresh button while loading', (tester) async {
    await pumpScreen(tester, const CoinRatesLoading('EUR'));

    await tester.tap(find.byTooltip('Refresh'));

    verifyNever(() => cubit.fetchRates(any()));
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
      ('rates load', const CoinRatesLoaded('EUR', eurRates)),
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
          await pumpScreen(tester, const CoinRatesLoaded('EUR', eurRates));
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

      await pumpScreen(tester, const CoinRatesLoaded('EUR', eurRates));

      final pickerBar = find.ancestor(
        of: currencyPicker,
        matching: find.byType(Container),
      );
      expect(tester.getBottomLeft(pickerBar.first).dy, 720);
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
