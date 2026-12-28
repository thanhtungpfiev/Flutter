import 'dart:async';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_saved_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_app_logger.dart';
import '../../../../helpers/log_disk.dart';

class MockGetCoinRates extends Mock implements GetCoinRates {}

class MockGetSavedCoinRates extends Mock implements GetSavedCoinRates {}

class MockSaveSelectedCurrency extends Mock implements SaveSelectedCurrency {}

void main() {
  late FakeAppLogger logger;
  late DateTime time;
  late MockGetCoinRates getCoinRates;
  late MockGetSavedCoinRates getSavedCoinRates;
  late MockSaveSelectedCurrency saveSelectedCurrency;

  CoinRatesSnapshot snapshotOf(String currency, double rate, int day) =>
      CoinRatesSnapshot(
        rates: [CoinRate(crypto: 'BTC', currency: currency, rate: rate)],
        loadedAt: DateTime.utc(2026, 12, day, 7, 5),
      );
  final eurRates = snapshotOf('EUR', 40000, 24);
  final jpyRates = snapshotOf('JPY', 7000000, 24);
  final savedEur = snapshotOf('EUR', 39000, 23);
  const eurParams = GetCoinRatesParams(cryptos: cryptoList, currency: 'EUR');

  setUpAll(
    () => registerFallbackValue(
      const GetCoinRatesParams(cryptos: [], currency: ''),
    ),
  );

  setUp(() {
    logger = FakeAppLogger();
    time = DateTime.utc(2026, 12, 28, 7);
    getCoinRates = MockGetCoinRates();
    getSavedCoinRates = MockGetSavedCoinRates();
    saveSelectedCurrency = MockSaveSelectedCurrency();
    when(
      () => getSavedCoinRates(any()),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => saveSelectedCurrency(any()),
    ).thenAnswer((_) async => const Right(unit));
  });

  CoinRatesCubit buildCubit() => CoinRatesCubit(
    getCoinRates: getCoinRates,
    getSavedCoinRates: getSavedCoinRates,
    saveSelectedCurrency: saveSelectedCurrency,
    logger: logger,
    now: () => time,
  );

  group('F17 where the log of a load points', () {
    const source =
        'lib/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
    const loading = 'Future<void> fetchRates(';
    const answered = 'final result = await _getCoinRates(params);';
    const failed = 'final snapshot = onScreen ?? await saved;';
    late List<String> printed;
    late CoinRatesCubit cubit;

    String at(String function, String text, {String? after}) =>
        'coin_rates_cubit.dart:${lineOf(source, text, after: after)} '
        'CoinRatesCubit.$function';

    /// `<level> [<location>] <message>` of each event, without the error.
    List<String> events() => [
      for (final event in printed.skip(1))
        withoutColor(
          event,
        ).split('\n').first.substring(31).split(RegExp(' after |: ')).first,
    ];

    setUp(() {
      printed = [];
      cubit = CoinRatesCubit(
        getCoinRates: getCoinRates,
        getSavedCoinRates: getSavedCoinRates,
        saveSelectedCurrency: saveSelectedCurrency,
        logger: buildLogger(
          memoryDisk(),
          TestClock(),
          folderPath: null,
          console: printed.add,
        )..start(),
        now: () => time,
      );
      when(
        () => getSavedCoinRates(any()),
      ).thenAnswer((_) async => Right(savedEur));
    });

    tearDown(() => cubit.close());

    test(
      'a load that succeeds, with the saved prices shown meanwhile',
      () async {
        final answer = Completer<Either<Failure, CoinRatesSnapshot>>();
        when(() => getCoinRates(any())).thenAnswer((_) => answer.future);

        final load = cubit.fetchRates('EUR');
        await pumpEventQueue();
        answer.complete(Right(eurRates));
        await load;

        final started = at('fetchRates', 'emit(', after: loading);
        final shown = at('_showSaved', 'emit(CoinRatesLoading(params.currency');
        final logged = at('fetchRates', '_logLoad(', after: answered);
        final loaded = at('fetchRates', 'emit(CoinRatesLoaded(');
        expect(events(), [
          'INFO [$started] State changed to CoinRatesLoading',
          'INFO [$shown] State changed to CoinRatesLoading',
          'INFO [$logged] Loaded EUR in 0 ms',
          'INFO [$loaded] State changed to CoinRatesLoaded',
        ]);
      },
    );

    for (final (auto, level) in [(false, 'ERROR'), (true, 'WARNING')]) {
      test('a failed load, auto refresh: $auto', () async {
        when(
          () => getCoinRates(any()),
        ).thenAnswer((_) async => const Left(NetworkFailure('offline')));

        await cubit.fetchRates('EUR', isAutoRefresh: auto);

        final logged = at('fetchRates', '_logLoad(', after: answered);
        final shown = at('fetchRates', 'emit(', after: failed);
        expect(
          events(),
          containsAllInOrder([
            '$level [$logged] Loading EUR failed',
            'INFO [$shown] State changed to CoinRatesError',
          ]),
        );
      });
    }
  });

  test('starts with the default currency', () {
    expect(buildCubit().state, const CoinRatesInitial(defaultCurrency));
  });

  blocTest<CoinRatesCubit, CoinRatesState>(
    'emits [Loading, Loaded] when rates are fetched',
    build: buildCubit,
    setUp: () => when(
      () => getCoinRates(any()),
    ).thenAnswer((_) async => Right(eurRates)),
    act: (cubit) => cubit.fetchRates('EUR'),
    expect: () => [
      const CoinRatesLoading('EUR'),
      CoinRatesLoaded('EUR', eurRates),
    ],
    verify: (_) => verify(
      () => getCoinRates(
        const GetCoinRatesParams(cryptos: cryptoList, currency: 'EUR'),
      ),
    ).called(1),
  );

  blocTest<CoinRatesCubit, CoinRatesState>(
    'emits [Loading, Error] with the failure message, without the status code',
    build: buildCubit,
    setUp: () => when(() => getCoinRates(any())).thenAnswer(
      (_) async => const Left(
        ServerFailure(message: 'Too many requests', statusCode: '429'),
      ),
    ),
    act: (cubit) => cubit.fetchRates('EUR'),
    expect: () => [
      const CoinRatesLoading('EUR'),
      const CoinRatesError('EUR', 'Too many requests'),
    ],
  );

  final slowEur = Completer<Either<Failure, CoinRatesSnapshot>>();
  blocTest<CoinRatesCubit, CoinRatesState>(
    'does not call the use case again while a request is running',
    build: buildCubit,
    setUp: () => when(() => getCoinRates(any())).thenAnswer((invocation) {
      final params = invocation.positionalArguments.first as GetCoinRatesParams;
      final ResultFuture<CoinRatesSnapshot> result = params.currency == 'EUR'
          ? slowEur.future
          : Future.value(Right(jpyRates));
      return result;
    }),
    act: (cubit) async {
      final eur = cubit.fetchRates('EUR');
      final jpy = cubit.fetchRates('JPY');
      final eurAgain = cubit.fetchRates('EUR');
      slowEur.complete(Right(eurRates));
      await Future.wait([eur, jpy, eurAgain]);
    },
    expect: () => [
      const CoinRatesLoading('EUR'),
      CoinRatesLoaded('EUR', eurRates),
    ],
    verify: (_) {
      verify(() => getCoinRates(any())).called(1);
      // A call skipped by the F10 guard must not save its currency either.
      verify(() => saveSelectedCurrency('EUR')).called(1);
      verifyNever(() => saveSelectedCurrency('JPY'));
    },
  );

  final slowAfterClose = Completer<Either<Failure, CoinRatesSnapshot>>();
  blocTest<CoinRatesCubit, CoinRatesState>(
    'does not emit when the request answers after the cubit is closed',
    build: buildCubit,
    setUp: () => when(
      () => getCoinRates(any()),
    ).thenAnswer((_) => slowAfterClose.future),
    act: (cubit) async {
      final eur = cubit.fetchRates('EUR');
      await cubit.close();
      slowAfterClose.complete(Right(eurRates));
      await eur;
    },
    expect: () => [CoinRatesLoading('EUR')],
    errors: () => isEmpty,
  );

  var calls = 0;
  blocTest<CoinRatesCubit, CoinRatesState>(
    'loads again once the running request has failed',
    build: buildCubit,
    setUp: () => when(() => getCoinRates(any())).thenAnswer(
      (_) async => calls++ == 0
          ? const Left(ServerFailure(message: 'Too many requests'))
          : Right(eurRates),
    ),
    act: (cubit) async {
      await cubit.fetchRates('EUR');
      await cubit.fetchRates('EUR');
    },
    expect: () => [
      const CoinRatesLoading('EUR'),
      const CoinRatesError('EUR', 'Too many requests'),
      const CoinRatesLoading('EUR'),
      CoinRatesLoaded('EUR', eurRates),
    ],
    verify: (_) => verify(() => getCoinRates(any())).called(2),
  );

  group('F6 remembers the selected currency', () {
    void answerEur() => when(
      () => getCoinRates(any()),
    ).thenAnswer((_) async => Right(eurRates));

    blocTest<CoinRatesCubit, CoinRatesState>(
      'saves the currency when a load of another currency starts',
      build: buildCubit,
      setUp: answerEur,
      act: (cubit) => cubit.fetchRates('EUR'),
      verify: (_) => verify(() => saveSelectedCurrency('EUR')).called(1),
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not save when the same currency is loaded again',
      build: buildCubit,
      seed: () => CoinRatesLoaded('EUR', eurRates),
      setUp: answerEur,
      act: (cubit) => cubit.fetchRates('EUR'),
      expect: () => [
        CoinRatesLoading('EUR', snapshot: eurRates, hasFreshPrices: true),
        CoinRatesLoaded('EUR', eurRates),
      ],
      verify: (_) => verifyNever(() => saveSelectedCurrency(any())),
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'shows prices even when saving fails',
      build: buildCubit,
      setUp: () {
        answerEur();
        when(() => saveSelectedCurrency(any())).thenAnswer(
          (_) async =>
              const Left(CacheFailure(message: 'Could not save settings')),
        );
      },
      act: (cubit) => cubit.fetchRates('EUR'),
      expect: () => [
        const CoinRatesLoading('EUR'),
        CoinRatesLoaded('EUR', eurRates),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'shows prices while saving has not finished',
      build: buildCubit,
      setUp: () {
        answerEur();
        when(
          () => saveSelectedCurrency(any()),
        ).thenAnswer((_) => Completer<Either<Failure, Unit>>().future);
      },
      // Not awaited: if the cubit waited for the save, this load would never
      // end and only Loading would be emitted.
      act: (cubit) => unawaited(cubit.fetchRates('EUR')),
      expect: () => [
        const CoinRatesLoading('EUR'),
        CoinRatesLoaded('EUR', eurRates),
      ],
    );
  });

  group('F7 saved prices', () {
    const message = 'No internet connection';
    final loadingSaved = CoinRatesLoading('EUR', snapshot: savedEur);
    late Completer<Either<Failure, CoinRatesSnapshot>> load;
    late Completer<Either<Failure, CoinRatesSnapshot?>> read;

    setUp(() {
      load = Completer();
      read = Completer();
      when(() => getCoinRates(any())).thenAnswer((_) => load.future);
      when(() => getSavedCoinRates(any())).thenAnswer((_) => read.future);
    });

    blocTest<CoinRatesCubit, CoinRatesState>(
      'shows saved prices while loading, then the new ones',
      build: buildCubit,
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        read.complete(Right(savedEur));
        await pumpEventQueue();
        load.complete(Right(eurRates));
        await fetch;
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        loadingSaved,
        CoinRatesLoaded('EUR', eurRates),
      ],
      verify: (_) => verify(() => getSavedCoinRates(eurParams)).called(1),
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'keeps saved prices when loading fails',
      build: buildCubit,
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        read.complete(Right(savedEur));
        await pumpEventQueue();
        load.complete(const Left(NetworkFailure()));
        await fetch;
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        loadingSaved,
        CoinRatesError('EUR', message, snapshot: savedEur),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'waits for the saved prices before reporting a failure',
      build: buildCubit,
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        load.complete(const Left(NetworkFailure()));
        await pumpEventQueue();
        expect(cubit.state, const CoinRatesLoading('EUR'));
        read.complete(Right(savedEur));
        await fetch;
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        loadingSaved,
        CoinRatesError('EUR', message, snapshot: savedEur),
      ],
    );

    for (final (name, saved) in <(String, Either<Failure, CoinRatesSnapshot?>)>[
      (
        'shows no prices when loading fails and nothing is saved',
        const Right(null),
      ),
      (
        'treats unreadable saved prices as none',
        const Left(CacheFailure(message: 'Could not read saved settings')),
      ),
    ]) {
      blocTest<CoinRatesCubit, CoinRatesState>(
        name,
        build: buildCubit,
        act: (cubit) async {
          final fetch = cubit.fetchRates('EUR');
          read.complete(saved);
          load.complete(const Left(NetworkFailure()));
          await fetch;
        },
        expect: () => [
          const CoinRatesLoading('EUR'),
          const CoinRatesError('EUR', message),
        ],
      );
    }

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not let late saved prices replace newer ones',
      build: buildCubit,
      act: (cubit) async {
        final first = cubit.fetchRates('EUR');
        load.complete(Right(eurRates));
        await first;
        load = Completer();
        final refresh = cubit.fetchRates('EUR');
        read.complete(Right(savedEur));
        await pumpEventQueue();
        load.complete(Right(eurRates));
        await refresh;
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        CoinRatesLoaded('EUR', eurRates),
        CoinRatesLoading('EUR', snapshot: eurRates, hasFreshPrices: true),
        CoinRatesLoaded('EUR', eurRates),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not show late saved prices under another currency',
      build: buildCubit,
      act: (cubit) async {
        final eur = cubit.fetchRates('EUR');
        load.complete(Right(eurRates));
        await eur;
        final eurRead = read;
        load = Completer();
        read = Completer();
        final jpy = cubit.fetchRates('JPY');
        eurRead.complete(Right(savedEur));
        await pumpEventQueue();
        load.complete(Right(jpyRates));
        await jpy;
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        CoinRatesLoaded('EUR', eurRates),
        const CoinRatesLoading('JPY'),
        CoinRatesLoaded('JPY', jpyRates),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not emit saved prices read after the cubit is closed',
      build: buildCubit,
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        await cubit.close();
        read.complete(Right(savedEur));
        await pumpEventQueue();
        load.complete(Right(eurRates));
        await fetch;
      },
      expect: () => [const CoinRatesLoading('EUR')],
      errors: () => isEmpty,
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not report a failure when closed while waiting for the saved '
      'prices',
      build: buildCubit,
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        load.complete(const Left(NetworkFailure()));
        await pumpEventQueue();
        await cubit.close();
        read.complete(Right(savedEur));
        await fetch;
      },
      expect: () => [const CoinRatesLoading('EUR')],
      errors: () => isEmpty,
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'shows new prices while reading saved ones has not finished',
      build: buildCubit,
      // Not awaited: waiting for the read would leave only Loading.
      act: (cubit) {
        unawaited(cubit.fetchRates('EUR'));
        load.complete(Right(eurRates));
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        CoinRatesLoaded('EUR', eurRates),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not carry prices over to another currency',
      build: buildCubit,
      seed: () => CoinRatesLoaded('EUR', eurRates),
      act: (cubit) async {
        final fetch = cubit.fetchRates('JPY');
        read.complete(const Right(null));
        load.complete(const Left(NetworkFailure()));
        await fetch;
      },
      expect: () => [
        const CoinRatesLoading('JPY'),
        const CoinRatesError('JPY', message),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'keeps the prices on screen as fresh when reloading after a '
      'successful load',
      build: buildCubit,
      seed: () => CoinRatesLoaded('EUR', eurRates),
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        load.complete(const Left(NetworkFailure()));
        await fetch;
      },
      expect: () => [
        CoinRatesLoading('EUR', snapshot: eurRates, hasFreshPrices: true),
        CoinRatesError('EUR', message, snapshot: eurRates),
      ],
      verify: (_) => verifyNever(() => getSavedCoinRates(any())),
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not mark prices as fresh when reloading after a failure',
      build: buildCubit,
      seed: () => CoinRatesError('EUR', message, snapshot: eurRates),
      act: (cubit) async {
        final fetch = cubit.fetchRates('EUR');
        load.complete(Right(eurRates));
        await fetch;
      },
      expect: () => [
        CoinRatesLoading('EUR', snapshot: eurRates),
        CoinRatesLoaded('EUR', eurRates),
      ],
    );

    blocTest<CoinRatesCubit, CoinRatesState>(
      'does not mark saved prices as fresh',
      build: buildCubit,
      // Saved prices on screen, the load fails, then Retry.
      act: (cubit) async {
        final first = cubit.fetchRates('EUR');
        read.complete(Right(savedEur));
        await pumpEventQueue();
        load.complete(const Left(NetworkFailure()));
        await first;
        load = Completer();
        final retry = cubit.fetchRates('EUR');
        load.complete(Right(eurRates));
        await retry;
      },
      expect: () => [
        const CoinRatesLoading('EUR'),
        loadingSaved,
        CoinRatesError('EUR', message, snapshot: savedEur),
        loadingSaved,
        CoinRatesLoaded('EUR', eurRates),
      ],
    );
  });

  // blocTest runs on real time. testWidgets is used only for its fake time:
  // no widget is built. Every test closes the cubit, or its timer is still
  // pending when the test ends.
  group('F8 auto refresh', () {
    const message = 'No internet connection';
    const minute = Duration(seconds: 60);
    const second = Duration(seconds: 1);
    // Currency of every load the use case was asked for, in order.
    late List<String> asked;
    late Either<Failure, CoinRatesSnapshot> answer;
    // While set, a load waits for it instead of answering at once.
    Completer<Either<Failure, CoinRatesSnapshot>>? held;

    setUp(() {
      asked = [];
      answer = Right(eurRates);
      held = null;
      when(() => getCoinRates(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.first as GetCoinRatesParams;
        asked.add(params.currency);
        return held?.future ?? Future.value(answer);
      });
    });

    testWidgets('loads the selected currency again every 60 seconds, not '
        'earlier', (tester) async {
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');

      await tester.pump(minute - second);
      expect(asked, ['EUR']);

      await tester.pump(second);
      expect(asked, ['EUR', 'EUR']);

      for (var i = 0; i < 3; i++) {
        await tester.pump(minute);
      }
      expect(asked, List.filled(5, 'EUR'));

      await cubit.close();
    });

    for (final (action, failFirst, currency) in [
      ('Refresh', false, 'EUR'),
      ('Retry after a failure', true, 'EUR'),
      ('another currency is picked', false, 'JPY'),
    ]) {
      testWidgets('counts 60 seconds again after $action', (tester) async {
        if (failFirst) answer = const Left(NetworkFailure());
        final cubit = buildCubit();
        await cubit.fetchRates('EUR');
        await tester.pump(const Duration(seconds: 50));
        answer = Right(eurRates);
        await cubit.fetchRates(currency);
        asked.clear();

        await tester.pump(minute - second);
        expect(asked, isEmpty);

        await tester.pump(second);
        expect(asked, [currency]);

        await cubit.close();
      });
    }

    testWidgets('does not start a second request when the minute is up during '
        'a load, and refreshes again afterwards', (tester) async {
      held = Completer();
      final cubit = buildCubit();
      final load = cubit.fetchRates('EUR');

      await tester.pump(const Duration(seconds: 150));
      expect(asked, ['EUR']);

      held!.complete(Right(eurRates));
      held = null;
      await load;
      await tester.pump(const Duration(seconds: 30));
      expect(asked, ['EUR', 'EUR']);

      await cubit.close();
    });

    testWidgets('keeps the prices and marks the failure of an auto refresh as '
        'silent', (tester) async {
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');
      answer = const Left(NetworkFailure());

      await tester.pump(minute);

      expect(
        cubit.state,
        CoinRatesError('EUR', message, snapshot: eurRates, isSilent: true),
      );
      await cubit.close();
    });

    testWidgets('does not mark a failure as silent when the user asked for the '
        'load', (tester) async {
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');
      await tester.pump(minute);
      answer = const Left(NetworkFailure());

      await cubit.fetchRates('EUR');

      expect(cubit.state, CoinRatesError('EUR', message, snapshot: eurRates));
      await cubit.close();
    });

    testWidgets('keeps refreshing after a failed auto refresh', (tester) async {
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');
      answer = const Left(NetworkFailure());
      await tester.pump(minute);
      answer = Right(eurRates);

      await tester.pump(minute);

      expect(asked, hasLength(3));
      expect(cubit.state, CoinRatesLoaded('EUR', eurRates));
      await cubit.close();
    });

    testWidgets('brings prices when the first load failed', (tester) async {
      answer = const Left(NetworkFailure());
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');
      answer = Right(eurRates);

      await tester.pump(minute);

      expect(cubit.state, CoinRatesLoaded('EUR', eurRates));
      await cubit.close();
    });

    testWidgets('stops refreshing once closed', (tester) async {
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');

      await cubit.close();
      await tester.pump(minute * 2);

      expect(asked, ['EUR']);
    });

    testWidgets('leaves no timer behind when closed during a load', (
      tester,
    ) async {
      held = Completer();
      final cubit = buildCubit();
      final load = cubit.fetchRates('EUR');

      await cubit.close();
      held!.complete(Right(eurRates));
      await load;

      // A timer still pending here fails the test by itself.
    });

    testWidgets('counts 60 seconds again when asked to', (tester) async {
      final cubit = buildCubit();
      await cubit.fetchRates('EUR');
      await tester.pump(const Duration(seconds: 50));

      cubit.restartAutoRefresh();

      await tester.pump(minute - second);
      expect(asked, ['EUR']);
      await tester.pump(second);
      expect(asked, ['EUR', 'EUR']);
      await cubit.close();
    });
  });

  group('F15 log', () {
    final ErrorOrigin origin = (
      error: StateError('boom'),
      stackTrace: StackTrace.fromString('#0 here'),
      response: 'status 502, body "no"',
    );
    final failure = ServerFailure(message: 'Failed', origin: origin);

    /// The load answers [result], [took] after it was asked for.
    void answer(
      Either<Failure, CoinRatesSnapshot> result, {
      Duration took = const Duration(milliseconds: 812),
    }) => when(() => getCoinRates(any())).thenAnswer((_) async {
      time = time.add(took);
      return result;
    });

    test('logs a load with its currency and milliseconds', () async {
      answer(
        Right(eurRates),
        took: const Duration(seconds: 1, milliseconds: 5),
      );
      final cubit = buildCubit();

      await cubit.fetchRates('EUR');

      expect(logger.loads, [
        (
          level: LogLevel.info,
          message: 'Loaded EUR in 1005 ms',
          error: null,
          trace: null,
        ),
      ]);
      await cubit.close();
    });

    for (final (isAutoRefresh, level) in [
      (false, LogLevel.error),
      (true, LogLevel.warning),
    ]) {
      test('logs a failed load once with the original error, as an error when '
          'the user asked and as a warning on auto refresh: '
          '${level.name}', () async {
        answer(Left(failure));
        final cubit = buildCubit();

        await cubit.fetchRates('EUR', isAutoRefresh: isAutoRefresh);

        expect(logger.loads, [
          (
            level: level,
            message: 'Loading EUR failed after 812 ms, status 502, body "no"',
            error: origin.error,
            trace: origin.stackTrace,
          ),
        ]);
        await cubit.close();
      });
    }

    test('logs a failed load without a response', () async {
      answer(const Left(NetworkFailure()));
      final cubit = buildCubit();

      await cubit.fetchRates('EUR');

      expect(logger.loads.single.message, 'Loading EUR failed after 812 ms');
      await cubit.close();
    });

    test('logs a load whose result is dropped because the cubit was '
        'closed', () async {
      final held = Completer<Either<Failure, CoinRatesSnapshot>>();
      when(() => getCoinRates(any())).thenAnswer((_) => held.future);
      final cubit = buildCubit();
      final load = cubit.fetchRates('EUR');
      await cubit.close();
      logger.events.clear();

      time = time.add(const Duration(milliseconds: 40));
      held.complete(Right(eurRates));
      await load;

      expect(
        [for (final event in logger.events) event.message],
        ['Loaded EUR in 40 ms'],
      );
    });

    test('logs nothing for a load that is skipped', () async {
      final held = Completer<Either<Failure, CoinRatesSnapshot>>();
      when(() => getCoinRates(any())).thenAnswer((_) => held.future);
      final cubit = buildCubit();
      final load = cubit.fetchRates('EUR');
      logger.events.clear();

      await cubit.fetchRates('JPY');

      expect(logger.events, isEmpty);
      held.complete(Right(eurRates));
      await load;
      await cubit.close();
    });

    test('logs the failure without waiting for the saved prices', () async {
      final slowSaved = Completer<Either<Failure, CoinRatesSnapshot?>>();
      when(() => getSavedCoinRates(any())).thenAnswer((_) => slowSaved.future);
      answer(Left(failure));
      final cubit = buildCubit();

      final load = cubit.fetchRates('EUR');
      await pumpEventQueue();

      expect(logger.loads, hasLength(1));
      slowSaved.complete(const Right(null));
      await load;
      await cubit.close();
    });

    test('logs only the name of each new state', () async {
      when(
        () => getSavedCoinRates(any()),
      ).thenAnswer((_) async => Right(savedEur));
      final held = Completer<Either<Failure, CoinRatesSnapshot>>();
      when(() => getCoinRates(any())).thenAnswer((_) => held.future);
      final cubit = buildCubit();

      final load = cubit.fetchRates('EUR');
      await pumpEventQueue();
      held.complete(Right(eurRates));
      await load;
      answer(Left(failure));
      await cubit.fetchRates('EUR');

      final states = [
        for (final event in logger.events)
          if (event.message.startsWith('State changed to ')) event,
      ];
      expect(
        [for (final event in states) event.message],
        [
          'State changed to CoinRatesLoading',
          'State changed to CoinRatesLoading',
          'State changed to CoinRatesLoaded',
          'State changed to CoinRatesLoading',
          'State changed to CoinRatesError',
        ],
      );
      expect(
        states.every((e) => e.level == LogLevel.info && e.error == null),
        isTrue,
      );
      await cubit.close();
    });
  });
}
