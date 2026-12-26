import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the cents and groups thousands', () {
    expect(formatPrice(46942.5, 'USD'), '46,942.50');
  });

  test('keeps the decimals of small rates instead of rounding them away', () {
    expect(formatPrice(39.36, 'USD'), '39.36');
    expect(formatPrice(0.05, 'USD'), '0.05');
  });

  test("follows the currency's own number of decimals", () {
    expect(formatPrice(7139729, 'JPY'), '7,139,729');
  });
}
