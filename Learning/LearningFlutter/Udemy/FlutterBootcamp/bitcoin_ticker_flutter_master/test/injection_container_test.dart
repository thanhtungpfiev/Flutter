import 'dart:io';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app version is the version of pubspec.yaml', () {
    final declared = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);

    expect(appVersion, declared);
  });

  group('the console of the log', () {
    tearDown(() => sl.reset());

    for (final (name, console, has) in <(String, void Function(String)?, bool)>[
      ('is missing by default, as in a release build', null, false),
      ('is there when init is given one', (_) {}, true),
    ]) {
      test(name, () async {
        await init(console: console);

        expect(sl<AppLogger>().hasConsole, has);
      });
    }
  });
}
