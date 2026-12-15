import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the cents and groups thousands', () {
    expect(formatPrice(46942.5, 'USD'), '46,942.50 USD');
  });

  test('keeps the decimals of small rates instead of rounding them away', () {
    expect(formatPrice(39.36, 'USD'), '39.36 USD');
    expect(formatPrice(0.05, 'USD'), '0.05 USD');
  });

  test("follows the currency's own number of decimals", () {
    expect(formatPrice(7139729, 'JPY'), '7,139,729 JPY');
  });

  test('tells apart currencies that share a symbol', () {
    // AUD/USD both use "$", CNY/JPY "¥", NOK/SEK "kr".
    expect(formatPrice(1, 'AUD'), isNot(formatPrice(1, 'USD')));
    expect(formatPrice(1, 'NOK'), isNot(formatPrice(1, 'SEK')));
  });
}
