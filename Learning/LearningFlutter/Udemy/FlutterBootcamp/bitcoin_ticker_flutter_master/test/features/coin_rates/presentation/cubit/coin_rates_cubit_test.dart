import 'dart:async';

import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/save_selected_currency.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockGetCoinRates extends Mock implements GetCoinRates {}

class MockSaveSelectedCurrency extends Mock implements SaveSelectedCurrency {}

void main() {
  late MockGetCoinRates getCoinRates;
  late MockSaveSelectedCurrency saveSelectedCurrency;

  const eurRates = [CoinRate(crypto: 'BTC', currency: 'EUR', rate: 40000)];
  const jpyRates = [CoinRate(crypto: 'BTC', currency: 'JPY', rate: 7000000)];

  setUpAll(
    () => registerFallbackValue(
      const GetCoinRatesParams(cryptos: [], currency: ''),
    ),
  );

  setUp(() {
    getCoinRates = MockGetCoinRates();
    saveSelectedCurrency = MockSaveSelectedCurrency();
    when(
      () => saveSelectedCurrency(any()),
    ).thenAnswer((_) async => const Right(unit));
  });

  CoinRatesCubit buildCubit() => CoinRatesCubit(
    getCoinRates: getCoinRates,
    saveSelectedCurrency: saveSelectedCurrency,
  );

  test('starts with the default currency', () {
    expect(buildCubit().state, const CoinRatesInitial(defaultCurrency));
  });

  blocTest<CoinRatesCubit, CoinRatesState>(
    'emits [Loading, Loaded] when rates are fetched',
    build: buildCubit,
    setUp: () => when(
      () => getCoinRates(any()),
    ).thenAnswer((_) async => const Right(eurRates)),
    act: (cubit) => cubit.fetchRates('EUR'),
    expect: () => const [
      CoinRatesLoading('EUR'),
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
    expect: () => const [
      CoinRatesLoading('EUR'),
      CoinRatesError('EUR', 'Too many requests'),
    ],
  );

  final slowEur = Completer<Either<Failure, List<CoinRate>>>();
  blocTest<CoinRatesCubit, CoinRatesState>(
    'does not call the use case again while a request is running',
    build: buildCubit,
    setUp: () => when(() => getCoinRates(any())).thenAnswer((invocation) {
      final params = invocation.positionalArguments.first as GetCoinRatesParams;
      final ResultFuture<List<CoinRate>> result = params.currency == 'EUR'
          ? slowEur.future
          : Future.value(const Right(jpyRates));
      return result;
    }),
    act: (cubit) async {
      final eur = cubit.fetchRates('EUR');
      final jpy = cubit.fetchRates('JPY');
      final eurAgain = cubit.fetchRates('EUR');
      slowEur.complete(const Right(eurRates));
      await Future.wait([eur, jpy, eurAgain]);
    },
    expect: () => const [
      CoinRatesLoading('EUR'),
      CoinRatesLoaded('EUR', eurRates),
    ],
    verify: (_) {
      verify(() => getCoinRates(any())).called(1);
      // A call skipped by the F10 guard must not save its currency either.
      verify(() => saveSelectedCurrency('EUR')).called(1);
      verifyNever(() => saveSelectedCurrency('JPY'));
    },
  );

  final slowAfterClose = Completer<Either<Failure, List<CoinRate>>>();
  blocTest<CoinRatesCubit, CoinRatesState>(
    'does not emit when the request answers after the cubit is closed',
    build: buildCubit,
    setUp: () => when(
      () => getCoinRates(any()),
    ).thenAnswer((_) => slowAfterClose.future),
    act: (cubit) async {
      final eur = cubit.fetchRates('EUR');
      await cubit.close();
      slowAfterClose.complete(const Right(eurRates));
      await eur;
    },
    expect: () => const [CoinRatesLoading('EUR')],
    errors: () => isEmpty,
  );

  var calls = 0;
  blocTest<CoinRatesCubit, CoinRatesState>(
    'loads again once the running request has failed',
    build: buildCubit,
    setUp: () => when(() => getCoinRates(any())).thenAnswer(
      (_) async => calls++ == 0
          ? const Left(ServerFailure(message: 'Too many requests'))
          : const Right(eurRates),
    ),
    act: (cubit) async {
      await cubit.fetchRates('EUR');
      await cubit.fetchRates('EUR');
    },
    expect: () => const [
      CoinRatesLoading('EUR'),
      CoinRatesError('EUR', 'Too many requests'),
      CoinRatesLoading('EUR'),
      CoinRatesLoaded('EUR', eurRates),
    ],
    verify: (_) => verify(() => getCoinRates(any())).called(2),
  );

  group('F6 remembers the selected currency', () {
    void answerEur() => when(
      () => getCoinRates(any()),
    ).thenAnswer((_) async => const Right(eurRates));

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
      seed: () => const CoinRatesLoaded('EUR', eurRates),
      setUp: answerEur,
      act: (cubit) => cubit.fetchRates('EUR'),
      expect: () => const [
        CoinRatesLoading('EUR'),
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
      expect: () => const [
        CoinRatesLoading('EUR'),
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
      expect: () => const [
        CoinRatesLoading('EUR'),
        CoinRatesLoaded('EUR', eurRates),
      ],
    );
  });
}
