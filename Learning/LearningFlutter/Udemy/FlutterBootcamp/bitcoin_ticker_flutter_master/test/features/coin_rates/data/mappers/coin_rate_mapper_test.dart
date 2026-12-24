import 'package:bitcoin_ticker/features/coin_rates/data/mappers/coin_rate_mapper.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rate.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/entities/coin_rates_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toEntity keeps crypto, currency and rate', () {
    const model = CoinRateModel(crypto: 'ETH', currency: 'EUR', rate: 1234.56);

    expect(
      model.toEntity(),
      const CoinRate(crypto: 'ETH', currency: 'EUR', rate: 1234.56),
    );
  });

  test('toEntity keeps the rates and the time of a snapshot', () {
    final loadedAt = DateTime.utc(2026, 12, 24, 7, 5);
    final model = CoinRatesSnapshotModel(
      rates: const [
        CoinRateModel(crypto: 'ETH', currency: 'EUR', rate: 1234.56),
      ],
      loadedAt: loadedAt,
    );

    expect(
      model.toEntity(),
      CoinRatesSnapshot(
        rates: const [CoinRate(crypto: 'ETH', currency: 'EUR', rate: 1234.56)],
        loadedAt: loadedAt,
      ),
    );
  });
}
