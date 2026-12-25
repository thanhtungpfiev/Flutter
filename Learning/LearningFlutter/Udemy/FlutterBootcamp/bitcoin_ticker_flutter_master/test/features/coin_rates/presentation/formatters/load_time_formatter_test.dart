import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final loadedAt = DateTime.utc(2026, 12, 24, 7, 5, 32);

  for (final (zone, gmtOffset, time) in const [
    ('GMT+7', Duration(hours: 7), '24 Dec, 14:05:32'),
    ('GMT+5:30', Duration(hours: 5, minutes: 30), '24 Dec, 12:35:32'),
    ('GMT+12:45', Duration(hours: 12, minutes: 45), '24 Dec, 19:50:32'),
    ('GMT+0', Duration.zero, '24 Dec, 07:05:32'),
    ('GMT-3:30', Duration(hours: -3, minutes: -30), '24 Dec, 03:35:32'),
    // Far enough west to fall on the day before.
    ('GMT-9:30', Duration(hours: -9, minutes: -30), '23 Dec, 21:35:32'),
  ]) {
    test('writes the load time at $zone', () {
      expect(
        formatPricesFrom(loadedAt, gmtOffset: gmtOffset),
        'Prices from $time $zone',
      );
    });
  }

  test('pads the time but not the day', () {
    expect(
      formatPricesFrom(
        DateTime.utc(2026, 12, 4, 2, 5, 3),
        gmtOffset: const Duration(hours: 7),
      ),
      'Prices from 4 Dec, 09:05:03 GMT+7',
    );
  });

  test('breaks the line after the date when asked for two lines', () {
    expect(
      formatPricesFrom(
        loadedAt,
        gmtOffset: const Duration(hours: 7),
        twoLines: true,
      ),
      'Prices from 24 Dec,\n14:05:32 GMT+7',
    );
  });
}
