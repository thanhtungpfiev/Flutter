import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // `main()` cannot run in a test: both error handlers are global and it opens
  // the real disk. So its source is read, as windows_runner_test.dart does.
  test('main sends uncaught errors to the log before the app runs', () {
    final source = File('lib/main.dart').readAsStringSync();
    int at(String statement) {
      final match = RegExp(
        '^  ${RegExp.escape(statement)}',
        multiLine: true,
      ).firstMatch(source);
      expect(match, isNotNull, reason: 'main() has no `$statement`');
      return match!.start;
    }

    final init = at('await init();');
    final logging = at('logUncaughtErrors(sl<AppLogger>());');
    final run = at('runApp(');

    expect(logging, inExclusiveRange(init, run));
  });
}
