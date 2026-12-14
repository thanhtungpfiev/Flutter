import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/error/failures.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_remote_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/mappers/coin_rate_mapper.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:fpdart/fpdart.dart';

class CoinRateRepositoryImpl implements CoinRateRepository {
  const CoinRateRepositoryImpl(this._remote);

  final CoinRateRemoteDataSource _remote;

  @override
  ResultFuture<List<CoinRate>> getCoinRates({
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
      return Right(models.map((model) => model.toEntity()).toList());
    } on NetworkException catch (e) {
      return Left(NetworkFailure.fromException(e));
    } on ServerException catch (e) {
      return Left(ServerFailure.fromException(e));
    }
  }
}
