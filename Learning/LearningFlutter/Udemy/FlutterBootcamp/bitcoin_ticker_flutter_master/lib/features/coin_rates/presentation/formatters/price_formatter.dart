import 'package:intl/intl.dart';

/// Formats [rate] as a price in [currency] (ISO 4217 code), e.g.
/// `46,942.50 USD`, `7,139,729 JPY`.
///
/// Uses the currency's own number of decimals (JPY has none) and ends with
/// the ISO code rather than a symbol: several currencies in the app share
/// one (`$` for AUD/CAD/HKD/MXN/NZD/SGD/USD, `¥` for CNY/JPY, `kr` for
/// NOK/SEK). The locale is fixed to `en_US` to match the English-only UI.
String formatPrice(double rate, String currency) {
  final number = NumberFormat.currency(
    locale: 'en_US',
    name: currency,
    symbol: '',
  ).format(rate);
  return '$number $currency';
}
