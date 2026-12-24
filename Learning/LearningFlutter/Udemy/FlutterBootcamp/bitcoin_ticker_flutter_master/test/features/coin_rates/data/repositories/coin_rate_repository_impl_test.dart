import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/repositories/coin_rate_repository_impl.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRateRemoteDataSource extends Mock
    implements CoinRateRemoteDataSource {}

class MockCoinRateLocalDataSource extends Mock
    implements CoinRateLocalDataSource {}

void main() {
  late MockCoinRateRemoteDataSource remote;
  late MockCoinRateLocalDataSource local;
  late CoinRateRepositoryImpl repository;

  const cryptos = ['BTC', 'ETH'];
  const currency = 'USD';

  When<Future<List<CoinRateModel>>> stubRemote() => when(
    () => remote.getCoinRates(
      cryptos: any(named: 'cryptos'),
      currency: any(named: 'currency'),
    ),
  );

  setUp(() {
    remote = MockCoinRateRemoteDataSource();
    local = MockCoinRateLocalDataSource();
    repository = CoinRateRepositoryImpl(remote, local);
  });

  test('maps models to entities on success', () async {
    stubRemote().thenAnswer(
      (_) async => const [
        CoinRateModel(crypto: 'BTC', currency: currency, rate: 46942.5),
        CoinRateModel(crypto: 'ETH', currency: currency, rate: 1466),
      ],
    );

    final result = await repository.getCoinRates(
      cryptos: cryptos,
      currency: currency,
    );

    expect(result.getRight().toNullable(), const [
      CoinRate(crypto: 'BTC', currency: currency, rate: 46942.5),
      CoinRate(crypto: 'ETH', currency: currency, rate: 1466),
    ]);
    verify(
      () => remote.getCoinRates(cryptos: cryptos, currency: currency),
    ).called(1);
  });

  test('turns NetworkException into NetworkFailure', () async {
    stubRemote().thenThrow(
      const NetworkException(message: 'No internet connection'),
    );

    final result = await repository.getCoinRates(
      cryptos: cryptos,
      currency: currency,
    );

    expect(result, const Left<Failure, List<CoinRate>>(NetworkFailure()));
  });

  test('turns ServerException into ServerFailure', () async {
    stubRemote().thenThrow(
      const ServerException(
        message: 'Too many requests, try again in a minute',
        statusCode: '429',
      ),
    );

    final result = await repository.getCoinRates(
      cryptos: cryptos,
      currency: currency,
    );

    expect(
      result,
      const Left<Failure, List<CoinRate>>(
        ServerFailure(
          message: 'Too many requests, try again in a minute',
          statusCode: '429',
        ),
      ),
    );
  });

  group('selected currency', () {
    test('returns the saved currency from the local data source', () async {
      when(() => local.getSelectedCurrency()).thenAnswer((_) async => 'GBP');

      final result = await repository.getSelectedCurrency();

      expect(result, const Right<Failure, String?>('GBP'));
    });

    test('saves the currency through the local data source', () async {
      when(() => local.saveSelectedCurrency(any())).thenAnswer((_) async {});

      final result = await repository.saveSelectedCurrency('SEK');

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => local.saveSelectedCurrency('SEK')).called(1);
    });

    test('turns CacheException into CacheFailure when reading', () async {
      when(() => local.getSelectedCurrency()).thenThrow(
        const CacheException(message: 'Could not read saved settings'),
      );

      final result = await repository.getSelectedCurrency();

      expect(
        result,
        const Left<Failure, String?>(
          CacheFailure(message: 'Could not read saved settings'),
        ),
      );
    });

    test('turns CacheException into CacheFailure when saving', () async {
      when(
        () => local.saveSelectedCurrency(any()),
      ).thenThrow(const CacheException(message: 'Could not save settings'));

      final result = await repository.saveSelectedCurrency('SEK');

      expect(
        result,
        const Left<Failure, Unit>(
          CacheFailure(message: 'Could not save settings'),
        ),
      );
    });
  });
}
