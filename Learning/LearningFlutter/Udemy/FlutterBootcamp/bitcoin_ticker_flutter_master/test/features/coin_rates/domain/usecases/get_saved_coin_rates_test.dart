import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_saved_coin_rates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRateRepository extends Mock implements CoinRateRepository {}

void main() {
  late MockCoinRateRepository repository;
  late GetSavedCoinRates usecase;

  const params = GetCoinRatesParams(cryptos: ['BTC', 'ETH'], currency: 'USD');
  final snapshot = CoinRatesSnapshot(
    rates: const [
      CoinRate(crypto: 'BTC', currency: 'USD', rate: 46942.5),
      CoinRate(crypto: 'ETH', currency: 'USD', rate: 1466),
    ],
    loadedAt: DateTime.utc(2026, 12, 24, 7, 5),
  );

  setUp(() {
    repository = MockCoinRateRepository();
    usecase = GetSavedCoinRates(repository);
  });

  test('forwards call to repository and returns its result', () async {
    when(
      () => repository.getSavedCoinRates(
        cryptos: any(named: 'cryptos'),
        currency: any(named: 'currency'),
      ),
    ).thenAnswer((_) async => Right(snapshot));

    final result = await usecase(params);

    expect(result, Right<Failure, CoinRatesSnapshot?>(snapshot));
    verify(
      () => repository.getSavedCoinRates(
        cryptos: params.cryptos,
        currency: params.currency,
      ),
    ).called(1);
    verifyNoMoreInteractions(repository);
  });
}
