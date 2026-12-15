import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:equatable/equatable.dart';

class CoinRateModel extends Equatable {
  const CoinRateModel({
    required this.crypto,
    required this.currency,
    required this.rate,
  });

  /// Parses one coin entry of CoinGecko's `/simple/price` response,
  /// e.g. `{"usd": 46942.5}` for [crypto] `BTC` and [currency] `USD`.
  factory CoinRateModel.fromJson(
    DataMap json, {
    required String crypto,
    required String currency,
  }) => CoinRateModel(
    crypto: crypto,
    currency: currency,
    rate: (json[currency.toLowerCase()] as num).toDouble(),
  );

  final String crypto;
  final String currency;
  final double rate;

  DataMap toJson() => {currency.toLowerCase(): rate};

  @override
  List<Object?> get props => [crypto, currency, rate];
}
