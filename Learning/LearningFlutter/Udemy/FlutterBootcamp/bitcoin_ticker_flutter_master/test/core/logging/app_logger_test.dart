import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/log_disk.dart';

class _Unprintable {
  @override
  String toString() => throw StateError('no text');
}

void main() {
  const name = '2026-12-28_140532.log';

  group('F15 line format', () {
    final offsets = {
      const Duration(hours: 7): '2026-12-28 14:05:32.123 +07:00',
      -const Duration(hours: 3, minutes: 30): '2026-12-28 03:35:32.123 -03:30',
      Duration.zero: '2026-12-28 07:05:32.123 +00:00',
    };
    for (final MapEntry(key: offset, value: stamp) in offsets.entries) {
      testWidgets('writes date, time, offset and level: $stamp', (
        tester,
      ) async {
        final disk = memoryDisk();
        final logger = buildLogger(disk, TestClock()..offset = offset);

        logger
          ..start()
          ..log(LogLevel.info, 'an info')
          ..log(LogLevel.warning, 'a warning')
          ..log(LogLevel.error, 'an error');
        await settle(tester);

        expect(logLines(disk, logNames(disk).single), [
          '$stamp INFO App 1.3.0+4 started',
          '$stamp INFO an info',
          '$stamp WARNING a warning',
          '$stamp ERROR an error',
        ]);
      });
    }

    testWidgets('puts the stack trace right under a one line error', (
      tester,
    ) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock());

      logger.log(
        LogLevel.error,
        'Load\nfailed',
        error: const FormatException('first\r\nsecond\nthird'),
        stackTrace: StackTrace.fromString('#0 one\n#1 two\n'),
      );
      await settle(tester);

      expect(logLines(disk, name).skip(1), [
        '2026-12-28 14:05:32.123 +07:00 ERROR Load failed: FormatException: '
            'FormatException: first second third',
        '#0 one',
        '#1 two',
      ]);
      expect(readLog(disk, name), endsWith('#1 two\n'));
    });

    // Its `toString()` prints the text around the fault: from a saved file or
    // a response of CoinGecko that text holds prices.
    for (final (offset, place) in [(10, ' (at offset 10)'), (null, '')]) {
      testWidgets('does not write the source excerpt of a FormatException, '
          'offset $offset', (tester) async {
        final disk = memoryDisk();
        final logger = buildLogger(disk, TestClock());

        logger.log(
          LogLevel.warning,
          'Could not read',
          error: FormatException(
            'Unexpected character',
            '{"BTC": 46942.5,,}',
            offset,
          ),
        );
        await settle(tester);

        expect(
          logLines(disk, name).skip(1).single,
          '2026-12-28 14:05:32.123 +07:00 WARNING Could not read: '
          'FormatException: FormatException: Unexpected character$place',
        );
      });
    }

    testWidgets('does not write DEBUG', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logger.log(LogLevel.debug, 'secret detail');
      await settle(tester);

      expect(readLog(disk, name), isNot(contains('secret detail')));
      expect(logLines(disk, name), hasLength(1));
    });

    testWidgets('keeps the order of events', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      for (var i = 0; i < 50; i++) {
        logger.log(LogLevel.info, 'event $i');
        if (i % 7 == 0) await tester.pump();
      }
      await settle(tester);

      expect(
        [for (final line in logLines(disk, name).skip(1)) line.split(' ').last],
        [for (var i = 0; i < 50; i++) '$i'],
      );
    });

    testWidgets('writes without waiting for a timer', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logger.log(LogLevel.info, 'now');
      // No time passes: only what is already due runs.
      await tester.pump();

      expect(logLines(disk, name).last, endsWith('INFO now'));
    });
  });

  group('F15 does not break the app', () {
    testWidgets('does nothing without a folder', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock(), folderPath: null);

      logger
        ..start()
        ..log(LogLevel.error, 'lost');
      await settle(tester);

      expect(disk.directory(logFolder).existsSync(), isFalse);
    });

    testWidgets('never throws, also when toString of the error throws', (
      tester,
    ) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logger
        ..log(LogLevel.error, 'bad', error: _Unprintable())
        ..log(LogLevel.info, 'still alive');
      await settle(tester);

      expect(logLines(disk, name), hasLength(2));
      expect(logLines(disk, name).last, endsWith('still alive'));
    });
  });

  group('F15 hides the local app data path', () {
    const accented = r'C:\Users\Nguyễn An (x)\AppData\Local';
    final cases = <String, (String, String, String)>{
      'backslashes': (
        localAppData,
        r'open C:\Users\An\AppData\Local\x.json',
        r'open %LOCALAPPDATA%\x.json',
      ),
      'slashes': (
        localAppData,
        'open C:/Users/An/AppData/Local/x',
        'open %LOCALAPPDATA%/x',
      ),
      'doubled backslashes': (
        localAppData,
        r'open C:\\Users\\An\\AppData\\Local\\x',
        r'open %LOCALAPPDATA%\\x',
      ),
      'a file URI': (
        localAppData,
        'open file:///C:/Users/An/AppData/Local/x',
        'open file:///%LOCALAPPDATA%/x',
      ),
      'encoded separators and colon': (
        localAppData,
        'open C%3A%5CUsers%5cAn%2FAppData%2fLocal%5Cx',
        'open %LOCALAPPDATA%%5Cx',
      ),
      'a space and accented letters as %XX': (
        accented,
        'at file:///C:/Users/Nguy%E1%BB%85n%20An%20%28x%29/AppData/Local/x',
        'at file:///%LOCALAPPDATA%/x',
      ),
      'punctuation in the user name': (
        r"C:\Users\a-b_c.d,e'f!g#h&i=j;k@l~m[n]{o}^p$q+r`s\AppData\Local",
        r"at C:\Users\a-b_c.d,e'f!g#h&i=j;k@l~m[n]{o}^p$q+r`s\AppData\Local\x",
        r'at %LOCALAPPDATA%\x',
      ),
      'another case': (
        accented,
        r'open c:\users\NGUYỄN AN (X)\appdata\local\x',
        r'open %LOCALAPPDATA%\x',
      ),
      'a folder that only starts the same': (
        localAppData,
        r'open C:\Users\An\AppData\LocalLow',
        'open %LOCALAPPDATA%Low',
      ),
      'no path to hide': ('', r'open C:\Users', r'open C:\Users'),
    };
    for (final MapEntry(key: title, value: (path, text, expected))
        in cases.entries) {
      testWidgets(title, (tester) async {
        final disk = memoryDisk();
        final logger = buildLogger(disk, TestClock(), localAppDataPath: path);

        logger.log(LogLevel.info, text);
        await settle(tester);

        expect(logLines(disk, name).last, endsWith('INFO $expected'));
      });
    }

    testWidgets('in the error and the stack trace', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock());

      logger.log(
        LogLevel.error,
        'Failed',
        error: r'at C:\Users\An\AppData\Local\a',
        stackTrace: StackTrace.fromString(
          '#0 (file:///C:/Users/An/AppData/Local/b.dart:1)',
        ),
      );
      await settle(tester);

      expect(readLog(disk, name), isNot(contains('Users')));
      expect('%LOCALAPPDATA%'.allMatches(readLog(disk, name)), hasLength(2));
    });
  });
}
