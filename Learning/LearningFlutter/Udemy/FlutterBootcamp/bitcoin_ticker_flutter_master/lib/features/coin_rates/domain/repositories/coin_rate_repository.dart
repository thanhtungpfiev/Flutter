import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';

abstract interface class CoinRateRepository {
  /// Returns one [CoinRate] per entry of [cryptos], in the same order.
  ResultFuture<List<CoinRate>> getCoinRates({
    required List<String> cryptos,
    required String currency,
  });

  /// The currency picked last time; `null` when nothing usable is saved.
  ResultFuture<String?> getSelectedCurrency();

  ResultVoid saveSelectedCurrency(String currency);
}
