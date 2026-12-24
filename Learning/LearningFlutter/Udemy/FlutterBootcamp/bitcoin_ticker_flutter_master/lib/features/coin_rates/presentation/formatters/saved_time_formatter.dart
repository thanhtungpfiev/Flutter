import 'package:intl/intl.dart' show DateFormat;

/// Says how old prices loaded at [loadedAt] are, e.g.
/// `Prices from 24 Dec, 14:05`, in the machine's time with a 24-hour clock.
/// The date is part of it: prices saved yesterday must not look like today's.
String formatPricesFrom(DateTime loadedAt) {
  final time = DateFormat('d MMM, HH:mm', 'en_US').format(loadedAt.toLocal());
  return 'Prices from $time';
}
