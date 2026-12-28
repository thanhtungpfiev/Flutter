import 'dart:async';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/repositories/coin_rate_repository_impl.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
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

  // The clock answers in the machine's time; what is kept must be UTC.
  final now = DateTime(2026, 12, 24, 14, 5);
  const models = [
    CoinRateModel(crypto: 'BTC', currency: currency, rate: 46942.5),
    CoinRateModel(crypto: 'ETH', currency: currency, rate: 1466),
  ];
  const rates = [
    CoinRate(crypto: 'BTC', currency: currency, rate: 46942.5),
    CoinRate(crypto: 'ETH', currency: currency, rate: 1466),
  ];
  final savedModel = CoinRatesSnapshotModel(
    rates: models,
    loadedAt: now.toUtc(),
  );
  final snapshot = CoinRatesSnapshot(rates: rates, loadedAt: now.toUtc());

  setUpAll(
    () => registerFallbackValue(
      CoinRatesSnapshotModel(rates: const [], loadedAt: DateTime.utc(2026)),
    ),
  );

  When<Future<void>> stubSaveRates() =>
      when(() => local.saveRates(any(), currency: any(named: 'currency')));

  setUp(() {
    remote = MockCoinRateRemoteDataSource();
    local = MockCoinRateLocalDataSource();
    repository = CoinRateRepositoryImpl(remote, local, now: () => now);
    stubSaveRates().thenAnswer((_) async {});
  });

  Future<Either<Failure, CoinRatesSnapshot>> load() =>
      repository.getCoinRates(cryptos: cryptos, currency: currency);

  test('maps models to entities on success', () async {
    stubRemote().thenAnswer((_) async => models);

    final result = await load();

    expect(result.getRight().toNullable()?.rates, rates);
    verify(
      () => remote.getCoinRates(cryptos: cryptos, currency: currency),
    ).called(1);
  });

  test('saves loaded prices with the time from the clock', () async {
    stubRemote().thenAnswer((_) async => models);

    final result = await load();

    expect(result, Right<Failure, CoinRatesSnapshot>(snapshot));
    verify(() => local.saveRates(savedModel, currency: currency)).called(1);
  });

  test('returns prices while saving has not finished', () async {
    stubRemote().thenAnswer((_) async => models);
    stubSaveRates().thenAnswer((_) => Completer<void>().future);

    expect(await load(), Right<Failure, CoinRatesSnapshot>(snapshot));
  });

  test('returns prices even when saving fails', () async {
    stubRemote().thenAnswer((_) async => models);
    stubSaveRates().thenAnswer(
      (_) async =>
          throw const CacheException(message: 'Could not save settings'),
    );

    expect(await load(), Right<Failure, CoinRatesSnapshot>(snapshot));
  });

  test('does not save when loading fails', () async {
    stubRemote().thenThrow(
      const NetworkException(message: 'No internet connection'),
    );

    await load();

    verifyNever(() => local.saveRates(any(), currency: any(named: 'currency')));
  });

  group('saved prices', () {
    When<Future<CoinRatesSnapshotModel?>> stubSaved() => when(
      () => local.getSavedRates(
        cryptos: any(named: 'cryptos'),
        currency: any(named: 'currency'),
      ),
    );

    Future<Either<Failure, CoinRatesSnapshot?>> read() =>
        repository.getSavedCoinRates(cryptos: cryptos, currency: currency);

    test('returns them as an entity', () async {
      stubSaved().thenAnswer((_) async => savedModel);

      expect(await read(), Right<Failure, CoinRatesSnapshot?>(snapshot));
      verify(
        () => local.getSavedRates(cryptos: cryptos, currency: currency),
      ).called(1);
    });

    test('returns null when nothing is saved', () async {
      stubSaved().thenAnswer((_) async => null);

      expect(await read(), const Right<Failure, CoinRatesSnapshot?>(null));
    });

    test('turns CacheException into CacheFailure', () async {
      stubSaved().thenThrow(
        const CacheException(message: 'Could not read saved settings'),
      );

      expect(
        await read(),
        const Left<Failure, CoinRatesSnapshot?>(
          CacheFailure(message: 'Could not read saved settings'),
        ),
      );
    });
  });

  test('turns NetworkException into NetworkFailure', () async {
    stubRemote().thenThrow(
      const NetworkException(message: 'No internet connection'),
    );

    final result = await repository.getCoinRates(
      cryptos: cryptos,
      currency: currency,
    );

    expect(result, const Left<Failure, CoinRatesSnapshot>(NetworkFailure()));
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
      const Left<Failure, CoinRatesSnapshot>(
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

  group('F15 original error', () {
    final ErrorOrigin origin = (
      error: StateError('boom'),
      stackTrace: StackTrace.fromString('#0 here'),
      response: 'status 200',
    );
    final errors = <String, Exception>{
      'server': ServerException(message: 'x', origin: origin),
      'network': NetworkException(message: 'x', origin: origin),
    };

    for (final MapEntry(key: kind, value: error) in errors.entries) {
      test('passes the original error on in the failure: $kind', () async {
        stubRemote().thenAnswer((_) => Future.error(error));

        final result = await load();

        expect(result.getLeft().toNullable()?.origin, origin);
      });
    }

    test('the original error does not change equality', () {
      expect(
        ServerException(message: 'x', origin: origin),
        const ServerException(message: 'x'),
      );
      expect(
        NetworkException(message: 'x', origin: origin),
        const NetworkException(message: 'x'),
      );
      expect(
        ServerFailure(message: 'x', origin: origin),
        const ServerFailure(message: 'x'),
      );
      expect(
        NetworkFailure.fromException(
          NetworkException(message: 'x', origin: origin),
        ),
        const NetworkFailure('x'),
      );
    });
  });
}
