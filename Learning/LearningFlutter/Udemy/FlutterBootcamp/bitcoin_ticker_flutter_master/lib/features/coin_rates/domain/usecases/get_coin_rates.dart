import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/repositories/coin_rate_repository.dart';
import 'package:equatable/equatable.dart';

class GetCoinRates implements UseCase<CoinRatesSnapshot, GetCoinRatesParams> {
  const GetCoinRates(this._repository);

  final CoinRateRepository _repository;

  @override
  ResultFuture<CoinRatesSnapshot> call(GetCoinRatesParams params) => _repository
      .getCoinRates(cryptos: params.cryptos, currency: params.currency);
}

class GetCoinRatesParams extends Equatable {
  const GetCoinRatesParams({required this.cryptos, required this.currency});

  final List<String> cryptos;
  final String currency;

  @override
  List<Object?> get props => [cryptos, currency];
}
