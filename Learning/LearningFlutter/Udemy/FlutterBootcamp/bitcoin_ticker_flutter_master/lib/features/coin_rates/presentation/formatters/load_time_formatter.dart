import 'package:intl/intl.dart' show DateFormat;

/// How far the machine's clock is ahead of GMT at [time]; daylight saving
/// changes it.
Duration machineGmtOffsetAt(DateTime time) => time.toLocal().timeZoneOffset;

/// Says when prices were loaded, e.g. `Prices from 24 Dec, 14:05:32 GMT+7`,
/// with a 24-hour clock that is [gmtOffset] ahead of GMT. The date is part of
/// it: prices saved yesterday must not look like today's. With [twoLines] the
/// line breaks after the date.
String formatPricesFrom(
  DateTime loadedAt, {
  required Duration gmtOffset,
  bool twoLines = false,
}) {
  final time = loadedAt.toUtc().add(gmtOffset);
  final date = DateFormat('d MMM,', 'en_US').format(time);
  final clock = DateFormat('HH:mm:ss', 'en_US').format(time);
  final minutes = gmtOffset.inMinutes.abs();
  final sign = gmtOffset.isNegative ? '-' : '+';
  final rest = minutes % 60;
  final zone =
      'GMT$sign${minutes ~/ 60}'
      '${rest == 0 ? '' : ':${'$rest'.padLeft(2, '0')}'}';
  return 'Prices from $date${twoLines ? '\n' : ' '}$clock $zone';
}
