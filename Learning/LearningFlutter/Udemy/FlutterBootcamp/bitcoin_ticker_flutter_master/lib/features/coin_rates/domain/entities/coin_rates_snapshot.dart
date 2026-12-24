import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:equatable/equatable.dart';

/// The rates of one load and when it happened.
class CoinRatesSnapshot extends Equatable {
  const CoinRatesSnapshot({required this.rates, required this.loadedAt});

  final List<CoinRate> rates;

  /// Always UTC; only the formatter turns it into the machine's time.
  final DateTime loadedAt;

  @override
  List<Object?> get props => [rates, loadedAt];
}
