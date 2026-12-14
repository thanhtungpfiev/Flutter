import 'package:equatable/equatable.dart';

class CoinRate extends Equatable {
  const CoinRate({
    required this.crypto,
    required this.currency,
    required this.rate,
  });

  /// Ticker symbol of the coin, e.g. `BTC`.
  final String crypto;

  /// Fiat currency code the rate is expressed in, e.g. `USD`.
  final String currency;

  final double rate;

  @override
  List<Object?> get props => [crypto, currency, rate];
}
