import 'package:bitcoin_ticker/core/storage/local_store.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';

/// The prices saved on this machine. Every failure is thrown as
/// `CacheException`, and `LocalStore` logs the error behind it.
abstract interface class CoinRateLocalDataSource {
  /// `null` when nothing usable is saved for [currency].
  Future<CoinRatesSnapshotModel?> getSavedRates({
    required List<String> cryptos,
    required String currency,
  });

  Future<void> saveRates(
    CoinRatesSnapshotModel snapshot, {
    required String currency,
  });
}

class CoinRateLocalDataSourceImpl implements CoinRateLocalDataSource {
  const CoinRateLocalDataSourceImpl(this._store);

  final LocalStore _store;

  static const _ratesKey = 'rates';

  @override
  Future<CoinRatesSnapshotModel?> getSavedRates({
    required List<String> cryptos,
    required String currency,
  }) async {
    final rates = (await _store.read())[_ratesKey];
    if (rates is! DataMap) return null;
    return CoinRatesSnapshotModel.tryFromJson(
      rates[currency],
      cryptos: cryptos,
      currency: currency,
    );
  }

  @override
  Future<void> saveRates(
    CoinRatesSnapshotModel snapshot, {
    required String currency,
  }) => _store.update((json) {
    final rates = json[_ratesKey];
    json[_ratesKey] = <String, dynamic>{
      if (rates is DataMap) ...rates,
      currency: snapshot.toJson(),
    };
  });
}
