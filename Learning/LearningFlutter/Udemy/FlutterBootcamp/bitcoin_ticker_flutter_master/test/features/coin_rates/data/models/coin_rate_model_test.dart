import 'dart:convert';

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../fixtures/fixture_reader.dart';

void main() {
  final json = jsonDecode(fixture('coin_rates_usd.json')) as DataMap;

  group('fromJson', () {
    test('reads the rate of the requested currency', () {
      final model = CoinRateModel.fromJson(
        json['bitcoin'] as DataMap,
        crypto: 'BTC',
        currency: 'USD',
      );

      expect(
        model,
        const CoinRateModel(crypto: 'BTC', currency: 'USD', rate: 46942.5),
      );
    });

    test('converts integer rates to double', () {
      final model = CoinRateModel.fromJson(
        json['ethereum'] as DataMap,
        crypto: 'ETH',
        currency: 'USD',
      );

      expect(model.rate, isA<double>());
      expect(model.rate, 1466.0);
    });
  });

  test('toJson keys the rate by lowercase currency', () {
    const model = CoinRateModel(crypto: 'LTC', currency: 'USD', rate: 39.36);

    expect(model.toJson(), {'usd': 39.36});
  });
}
