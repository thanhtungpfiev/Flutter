import 'dart:async';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/mappers/coin_rate_mapper.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:fpdart/fpdart.dart';

class CoinRateRepositoryImpl implements CoinRateRepository {
  const CoinRateRepositoryImpl(this._remote, this._local, {required Clock now})
    : _now = now;

  final CoinRateRemoteDataSource _remote;
  final CoinRateLocalDataSource _local;
  final Clock _now;

  @override
  ResultFuture<CoinRatesSnapshot> getCoinRates({
    required List<String> cryptos,
    required String currency,
  }) async {
    // No connectivity pre-check: behind a proxy the probe URLs are unreliable,
    // so "offline" is detected from the request itself (NetworkException).
    try {
      final models = await _remote.getCoinRates(
        cryptos: cryptos,
        currency: currency,
      );
      final snapshot = CoinRatesSnapshotModel(
        rates: models,
        loadedAt: _now().toUtc(),
      );
      // Not awaited: a slow or failed save never holds back the prices.
      unawaited(_save(snapshot, currency));
      return Right(snapshot.toEntity());
    } on NetworkException catch (e) {
      return Left(NetworkFailure.fromException(e));
    } on ServerException catch (e) {
      return Left(ServerFailure.fromException(e));
    }
  }

  @override
  ResultFuture<CoinRatesSnapshot?> getSavedCoinRates({
    required List<String> cryptos,
    required String currency,
  }) async {
    try {
      final saved = await _local.getSavedRates(
        cryptos: cryptos,
        currency: currency,
      );
      return Right(saved?.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure.fromException(e));
    }
  }

  Future<void> _save(CoinRatesSnapshotModel snapshot, String currency) async {
    try {
      await _local.saveRates(snapshot, currency: currency);
    } on CacheException {
      // The prices are on screen anyway; there is nothing the user can do.
    }
  }

  @override
  ResultFuture<String?> getSelectedCurrency() async {
    try {
      return Right(await _local.getSelectedCurrency());
    } on CacheException catch (e) {
      return Left(CacheFailure.fromException(e));
    }
  }

  @override
  ResultVoid saveSelectedCurrency(String currency) async {
    try {
      await _local.saveSelectedCurrency(currency);
      return const Right(unit);
    } on CacheException catch (e) {
      return Left(CacheFailure.fromException(e));
    }
  }
}
