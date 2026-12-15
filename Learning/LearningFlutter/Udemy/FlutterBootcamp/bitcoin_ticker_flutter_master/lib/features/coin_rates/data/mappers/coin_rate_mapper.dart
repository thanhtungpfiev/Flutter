import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';

extension CoinRateModelX on CoinRateModel {
  CoinRate toEntity() =>
      CoinRate(crypto: crypto, currency: currency, rate: rate);
}
