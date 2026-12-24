import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/saved_time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Built from the machine's time, so the expected text holds in any zone.
  DateTime utcOf(int day, int hour, int minute) =>
      DateTime(2026, 12, day, hour, minute).toUtc();

  test('shows the day and the 24-hour time of the machine', () {
    expect(formatPricesFrom(utcOf(24, 14, 5)), 'Prices from 24 Dec, 14:05');
  });

  test('pads the time but not the day', () {
    expect(formatPricesFrom(utcOf(4, 9, 5)), 'Prices from 4 Dec, 09:05');
  });
}
