import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';

abstract interface class CoinRateRepository {
  /// Loads one rate per entry of [cryptos], in the same order, and saves
  /// them for [currency].
  ResultFuture<CoinRatesSnapshot> getCoinRates({
    required List<String> cryptos,
    required String currency,
  });

  /// The rates saved by the last successful load for [currency]; `null` when
  /// nothing usable is saved.
  ResultFuture<CoinRatesSnapshot?> getSavedCoinRates({
    required List<String> cryptos,
    required String currency,
  });

  /// The currency picked last time; `null` when nothing usable is saved.
  ResultFuture<String?> getSelectedCurrency();

  ResultVoid saveSelectedCurrency(String currency);
}
