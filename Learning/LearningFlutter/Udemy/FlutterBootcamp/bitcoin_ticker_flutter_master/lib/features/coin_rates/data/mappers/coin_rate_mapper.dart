import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';

extension CoinRateModelX on CoinRateModel {
  CoinRate toEntity() =>
      CoinRate(crypto: crypto, currency: currency, rate: rate);
}

extension CoinRatesSnapshotModelX on CoinRatesSnapshotModel {
  CoinRatesSnapshot toEntity() => CoinRatesSnapshot(
    rates: rates.map((rate) => rate.toEntity()).toList(),
    loadedAt: loadedAt,
  );
}
