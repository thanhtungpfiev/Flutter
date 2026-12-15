import 'dart:async';

import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockGetCoinRates extends Mock implements GetCoinRates {}

void main() {
  late MockGetCoinRates getCoinRates;

  const eurRates = [CoinRate(crypto: 'BTC', currency: 'EUR', rate: 40000)];
  const jpyRates = [CoinRate(crypto: 'BTC', currency: 'JPY', rate: 7000000)];

  setUpAll(() => registerFallbackValue(const GetCoinRatesParams.empty()));

  setUp(() => getCoinRates = MockGetCoinRates());

  CoinRatesCubit buildCubit() => CoinRatesCubit(getCoinRates: getCoinRates);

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
    'emits [Loading, Error] with the failure message when fetching fails',
    build: buildCubit,
    setUp: () => when(() => getCoinRates(any())).thenAnswer(
      (_) async => const Left(
        ServerFailure(message: 'Too many requests', statusCode: '429'),
      ),
    ),
    act: (cubit) => cubit.fetchRates('EUR'),
    expect: () => const [
      CoinRatesLoading('EUR'),
      CoinRatesError('EUR', '429 Error: Too many requests'),
    ],
  );

  final slowEur = Completer<Either<Failure, List<CoinRate>>>();
  blocTest<CoinRatesCubit, CoinRatesState>(
    'ignores a stale result when another currency was picked meanwhile',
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
      await cubit.fetchRates('JPY');
      slowEur.complete(const Right(eurRates));
      await eur;
    },
    expect: () => const [
      CoinRatesLoading('EUR'),
      CoinRatesLoading('JPY'),
      CoinRatesLoaded('JPY', jpyRates),
    ],
  );
}
