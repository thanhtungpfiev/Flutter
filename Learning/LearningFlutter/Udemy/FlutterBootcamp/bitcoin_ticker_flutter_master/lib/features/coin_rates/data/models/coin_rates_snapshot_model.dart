import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:equatable/equatable.dart';

class CoinRatesSnapshotModel extends Equatable {
  const CoinRatesSnapshotModel({required this.rates, required this.loadedAt});

  final List<CoinRateModel> rates;

  /// Always UTC.
  final DateTime loadedAt;

  /// Parses what [toJson] wrote. `null` when it cannot be used: a coin of
  /// [cryptos] is missing, a price is not a number, or the time is unreadable.
  static CoinRatesSnapshotModel? tryFromJson(
    Object? json, {
    required List<String> cryptos,
    required String currency,
  }) {
    if (json is! DataMap) return null;
    final time = json[_timeKey];
    final prices = json[_pricesKey];
    if (time is! String || prices is! DataMap) return null;
    final loadedAt = DateTime.tryParse(time);
    if (loadedAt == null) return null;
    final rates = <CoinRateModel>[];
    for (final crypto in cryptos) {
      final price = prices[crypto];
      if (price is! num) return null;
      rates.add(
        CoinRateModel(
          crypto: crypto,
          currency: currency,
          rate: price.toDouble(),
        ),
      );
    }
    return CoinRatesSnapshotModel(rates: rates, loadedAt: loadedAt.toUtc());
  }

  static const _timeKey = 'loaded_at';
  static const _pricesKey = 'prices';

  /// Keyed by ticker, not by the provider's ids, so saved prices survive a
  /// change of provider.
  DataMap toJson() => {
    _timeKey: loadedAt.toIso8601String(),
    _pricesKey: {for (final rate in rates) rate.crypto: rate.rate},
  };

  @override
  List<Object?> get props => [rates, loadedAt];
}
