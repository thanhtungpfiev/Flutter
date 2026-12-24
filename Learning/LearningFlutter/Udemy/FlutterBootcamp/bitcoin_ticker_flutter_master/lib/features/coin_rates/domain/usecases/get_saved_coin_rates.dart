import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/usecases/get_coin_rates.dart';

class GetSavedCoinRates
    implements UseCase<CoinRatesSnapshot?, GetCoinRatesParams> {
  const GetSavedCoinRates(this._repository);

  final CoinRateRepository _repository;

  @override
  ResultFuture<CoinRatesSnapshot?> call(GetCoinRatesParams params) =>
      _repository.getSavedCoinRates(
        cryptos: params.cryptos,
        currency: params.currency,
      );
}
