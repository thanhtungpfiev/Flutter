import 'package:bitcoin_ticker/core/logging/app_logger.dart';

const _mb = 1024 * 1024;

/// The size of the logs out of the most they may take, for example
/// `3.2 MB of 50 MB` (F16). Files that hold anything never read as `0.0`.
String formatLogSize(int bytes) {
  final size = bytes > 0 && bytes < _mb / 10 ? 0.1 : bytes / _mb;
  return '${size.toStringAsFixed(1)} MB of '
      '${AppLogger.maxTotalBytes ~/ _mb} MB';
}

/// The version without its build number.
String formatVersion(String appVersion) =>
    appVersion == 'unknown' ? 'Unknown' : appVersion.split('+').first;
