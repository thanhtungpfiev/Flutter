import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CoinRatesSnapshotModel? parse(Object? json) =>
      CoinRatesSnapshotModel.tryFromJson(
        json,
        cryptos: const ['BTC', 'ETH'],
        currency: 'EUR',
      );

  const prices = {'BTC': 40000.5, 'ETH': 1200};
  const time = '2026-12-24T07:05:00.000Z';
  final model = CoinRatesSnapshotModel(
    rates: const [
      CoinRateModel(crypto: 'BTC', currency: 'EUR', rate: 40000.5),
      CoinRateModel(crypto: 'ETH', currency: 'EUR', rate: 1200),
    ],
    loadedAt: DateTime.utc(2026, 12, 24, 7, 5),
  );

  group('tryFromJson is unusable when', () {
    final cases = <String, Object?>{
      'it is not an object': [prices],
      'it is missing': null,
      'the time is missing': {'prices': prices},
      'the time is not a string': {'loaded_at': 1766559900, 'prices': prices},
      'the time cannot be read': {'loaded_at': 'today', 'prices': prices},
      'prices is not an object': {'loaded_at': time, 'prices': 3},
      'a coin is missing': {
        'loaded_at': time,
        'prices': {'BTC': 40000.5},
      },
      'a price is a string': {
        'loaded_at': time,
        'prices': {'BTC': '40000.5', 'ETH': 1200},
      },
    };
    for (final MapEntry(key: reason, value: json) in cases.entries) {
      test(reason, () => expect(parse(json), isNull));
    }
  });

  test('reads the prices of the requested coins', () {
    expect(parse({'loaded_at': time, 'prices': prices}), model);
  });

  test('reads the time as UTC', () {
    final parsed = parse({
      'loaded_at': '2026-12-24T14:05:00.000+07:00',
      'prices': prices,
    });

    expect(parsed?.loadedAt, DateTime.utc(2026, 12, 24, 7, 5));
  });

  test('reads a time without a zone as UTC', () {
    final parsed = parse({
      'loaded_at': '2026-12-24T07:05:00.000',
      'prices': prices,
    });

    expect(parsed?.loadedAt.isUtc, isTrue);
  });

  test('toJson writes the time in UTC and the price of each ticker', () {
    expect(model.toJson(), {
      'loaded_at': time,
      'prices': {'BTC': 40000.5, 'ETH': 1200.0},
    });
  });
}
