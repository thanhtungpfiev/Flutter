import 'package:bitcoin_ticker/features/settings/presentation/formatters/settings_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mb = 1024 * 1024;

  group('formatLogSize', () {
    for (final (bytes, shown) in const [
      (0, '0.0 MB of 50 MB'),
      (1, '0.1 MB of 50 MB'),
      (mb ~/ 10, '0.1 MB of 50 MB'),
      (3 * mb + mb ~/ 5, '3.2 MB of 50 MB'),
      (50 * mb, '50.0 MB of 50 MB'),
    ]) {
      test('writes $bytes bytes as $shown', () {
        expect(formatLogSize(bytes), shown);
      });
    }
  });

  group('formatVersion', () {
    for (final (version, shown) in const [
      ('1.4.0+5', '1.4.0'),
      ('1.4.0', '1.4.0'),
      ('unknown', 'Unknown'),
    ]) {
      test('writes $version as $shown', () {
        expect(formatVersion(version), shown);
      });
    }
  });
}
