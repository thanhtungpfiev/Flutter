import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRateRepository extends Mock implements CoinRateRepository {}

void main() {
  late MockCoinRateRepository repository;
  late GetCoinRates usecase;

  const params = GetCoinRatesParams(cryptos: ['BTC', 'ETH'], currency: 'USD');
  const rates = [
    CoinRate(crypto: 'BTC', currency: 'USD', rate: 46942.5),
    CoinRate(crypto: 'ETH', currency: 'USD', rate: 1466),
  ];

  setUp(() {
    repository = MockCoinRateRepository();
    usecase = GetCoinRates(repository);
  });

  test('forwards call to repository and returns its result', () async {
    when(
      () => repository.getCoinRates(
        cryptos: any(named: 'cryptos'),
        currency: any(named: 'currency'),
      ),
    ).thenAnswer((_) async => const Right(rates));

    final result = await usecase(params);

    expect(result, const Right<Failure, List<CoinRate>>(rates));
    verify(
      () => repository.getCoinRates(
        cryptos: params.cryptos,
        currency: params.currency,
      ),
    ).called(1);
    verifyNoMoreInteractions(repository);
  });
}
