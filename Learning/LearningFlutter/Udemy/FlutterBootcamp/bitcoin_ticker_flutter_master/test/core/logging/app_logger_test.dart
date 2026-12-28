import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/faulty_file_system.dart';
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
        final logger = buildLogger(disk, TestClock()..offset = offset)..start();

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
      final logger = buildLogger(disk, TestClock())..start();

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
        final logger = buildLogger(disk, TestClock())..start();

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
      final logger = buildLogger(disk, TestClock(), folderPath: null)..start();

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
        final logger = buildLogger(disk, TestClock(), localAppDataPath: path)
          ..start();

        logger.log(LogLevel.info, text);
        await settle(tester);

        expect(logLines(disk, name).last, endsWith('INFO $expected'));
      });
    }

    testWidgets('in the error and the stack trace', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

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

  /// The events of [LogLevel] that each level lets through.
  const taken = {
    LogThreshold.debug: ['debug', 'info', 'warning', 'error'],
    LogThreshold.info: ['info', 'warning', 'error'],
    LogThreshold.warning: ['warning', 'error'],
    LogThreshold.error: ['error'],
    LogThreshold.off: <String>[],
  };

  /// The last word of every line after the first one.
  List<String> events(List<String> lines) => [
    for (final line in lines.skip(1)) line.split(' ').last,
  ];

  void logOneOfEach(AppLogger logger) {
    for (final level in LogLevel.values) {
      logger.log(level, 'event ${level.name}');
    }
  }

  group('F16 what each level writes', () {
    for (final MapEntry(key: level, value: expected) in taken.entries) {
      testWidgets('writes the events of the level and above to the file: '
          '${level.name}', (tester) async {
        final disk = memoryDisk();
        final logger = buildLogger(disk, TestClock())
          ..start((file: level, console: LogThreshold.off));

        logOneOfEach(logger);
        await settle(tester);

        final lines = logNames(disk).isEmpty
            ? <String>[]
            : logLines(disk, name);
        expect(events(lines), expected);
      });

      testWidgets('prints the events of the level and above to the console: '
          '${level.name}', (tester) async {
        final printed = <String>[];
        final logger = buildLogger(
          memoryDisk(),
          TestClock(),
          console: printed.add,
        )..start((file: LogThreshold.off, console: level));

        logOneOfEach(logger);
        await settle(tester);

        // The first line is an INFO event, printed by debug and info only.
        final hasFirst = level.index <= LogThreshold.info.index;
        expect([
          for (final event in printed.skip(hasFirst ? 1 : 0))
            event.split(' ').last,
        ], expected);
      });
    }
  });

  group('F16 the line of a level change', () {
    for (final level in LogThreshold.values) {
      if (level == LogThreshold.off) continue;
      final next = level == LogThreshold.error
          ? LogThreshold.warning
          : LogThreshold.error;
      testWidgets('writes the first line and the level change at every level '
          'but Off: ${level.name}', (tester) async {
        final disk = memoryDisk();
        final logger = buildLogger(disk, TestClock())
          ..start((file: level, console: LogThreshold.off));

        logger.setFileLevel(next);
        await settle(tester);

        String title(LogThreshold value) =>
            '${value.name[0].toUpperCase()}${value.name.substring(1)}';
        expect(logLines(disk, name), [
          '2026-12-28 14:05:32.123 +07:00 INFO App 1.3.0+4 started',
          '2026-12-28 14:05:32.123 +07:00 INFO Log level changed from '
              '${title(level)} to ${title(next)}',
        ]);
      });
    }

    testWidgets('applies the new level to the events after it', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logger.log(LogLevel.debug, 'before');
      logger.setFileLevel(LogThreshold.debug);
      logger.log(LogLevel.debug, 'after');
      await settle(tester);

      expect(events(logLines(disk, name)), ['Debug', 'after']);
    });

    testWidgets('writes the old and new level as the last line before Off', (
      tester,
    ) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logger.log(LogLevel.info, 'kept');
      logger.setFileLevel(LogThreshold.off);
      logger.log(LogLevel.error, 'lost');
      await settle(tester);

      expect(logLines(disk, name).skip(1), [
        endsWith('INFO kept'),
        endsWith('INFO Log level changed from Info to Off'),
      ]);
    });

    testWidgets('picking the same level writes nothing', (tester) async {
      final disk = memoryDisk();
      final printed = <String>[];
      final logger = buildLogger(disk, TestClock(), console: printed.add)
        ..start();

      logger.setFileLevel(LogThreshold.info);
      await settle(tester);

      expect(logLines(disk, name), hasLength(1));
      expect(printed, hasLength(1));
    });
  });

  group('F16 Off', () {
    const off = (file: LogThreshold.off, console: LogThreshold.off);

    testWidgets('creates no file and no folder when started at Off', (
      tester,
    ) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start(off);

      logger.log(LogLevel.error, 'lost');
      await settle(tester);

      expect(disk.directory(logFolder).existsSync(), isFalse);
    });

    testWidgets('continues the file after Off', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logger.log(LogLevel.info, 'first');
      logger.setFileLevel(LogThreshold.off);
      await settle(tester);
      logger.log(LogLevel.error, 'lost');
      logger.setFileLevel(LogThreshold.info);
      logger.log(LogLevel.info, 'second');
      await settle(tester);

      expect(logNames(disk), [name]);
      expect(logLines(disk, name).skip(1), [
        endsWith('INFO first'),
        endsWith('INFO Log level changed from Info to Off'),
        endsWith('INFO Log level changed from Off to Info'),
        endsWith('INFO second'),
      ]);
    });

    testWidgets('creates a file when a level is picked after starting at Off', (
      tester,
    ) async {
      final disk = memoryDisk();
      final clock = TestClock();
      final logger = buildLogger(disk, clock)..start(off);
      await settle(tester);

      clock.now = startTime.add(const Duration(minutes: 1));
      logger.setFileLevel(LogThreshold.warning);
      await settle(tester);

      expect(logNames(disk), ['2026-12-28_140632.log']);
      expect(logLines(disk, logNames(disk).single), [
        '2026-12-28 14:06:32.123 +07:00 INFO App 1.3.0+4 started',
        '2026-12-28 14:06:32.123 +07:00 INFO Log level changed from Off to '
            'Warning',
      ]);
    });

    testWidgets('starts a new file when Off lasted past midnight', (
      tester,
    ) async {
      final disk = memoryDisk();
      final clock = TestClock();
      final logger = buildLogger(disk, clock)..start();
      logger.setFileLevel(LogThreshold.off);
      await settle(tester);

      clock.now = startTime.add(const Duration(days: 1));
      logger.setFileLevel(LogThreshold.info);
      await settle(tester);

      const next = '2026-12-29_140532.log';
      expect(logNames(disk), [name, next]);
      expect(logLines(disk, next), [
        endsWith('INFO App 1.3.0+4, continued from $name'),
        endsWith('INFO Log level changed from Off to Info'),
      ]);
    });
  });

  group('F16 applies from the first line', () {
    for (final level in [
      LogThreshold.debug,
      LogThreshold.error,
      LogThreshold.off,
    ]) {
      testWidgets('holds events until start, then filters them in order after '
          'the first line: ${level.name}', (tester) async {
        final disk = memoryDisk();
        final printed = <String>[];
        final logger = buildLogger(disk, TestClock(), console: printed.add);

        logger
          ..log(LogLevel.debug, 'event one')
          ..log(LogLevel.warning, 'event two')
          ..log(LogLevel.error, 'event three');
        await settle(tester);
        expect(disk.directory(logFolder).existsSync(), isFalse);
        expect(printed, isEmpty);

        logger.start((file: level, console: level));
        await settle(tester);

        final expected = {
          LogThreshold.debug: ['started', 'one', 'two', 'three'],
          LogThreshold.error: ['three'],
          LogThreshold.off: <String>[],
        }[level]!;
        expect([for (final event in printed) event.split(' ').last], expected);
        final written = logNames(disk).isEmpty
            ? <String>[]
            : [
                for (final line in logLines(disk, logNames(disk).single))
                  line.split(' ').last,
              ];
        // The file has the first line at every level but Off.
        expect(written, [
          if (level == LogThreshold.error) 'started',
          ...expected,
        ]);
      });
    }

    testWidgets('writes an uncaught error from before start to the file only', (
      tester,
    ) async {
      final disk = memoryDisk();
      final printed = <String>[];
      final logger = buildLogger(disk, TestClock(), console: printed.add);

      logger.logUncaught(StateError('early'), null);
      logger.start((file: LogThreshold.debug, console: LogThreshold.debug));
      await settle(tester);

      expect('Uncaught error'.allMatches(readLog(disk, name)), hasLength(1));
      // Flutter has printed it; only the first line is the logger's.
      expect(printed, [endsWith('INFO App 1.3.0+4 started')]);
    });

    testWidgets('keeps the time of a held event', (tester) async {
      final disk = memoryDisk();
      final clock = TestClock();
      final logger = buildLogger(disk, clock);

      logger.log(LogLevel.info, 'early');
      clock.now = startTime.add(const Duration(seconds: 4));
      logger
        ..start()
        ..start();
      await settle(tester);

      expect(logLines(disk, logNames(disk).single), [
        '2026-12-28 14:05:32.123 +07:00 INFO App 1.3.0+4 started',
        '2026-12-28 14:05:32.123 +07:00 INFO early',
      ]);
    });
  });

  group('F16 console', () {
    const debug = (file: LogThreshold.debug, console: LogThreshold.debug);

    testWidgets('prints exactly the lines of the file, path replaced', (
      tester,
    ) async {
      final disk = memoryDisk();
      final printed = <String>[];
      final logger = buildLogger(disk, TestClock(), console: printed.add)
        ..start(debug);

      logger.log(
        LogLevel.error,
        'Failed',
        error: r'at C:\Users\An\AppData\Local\a',
        stackTrace: StackTrace.fromString(
          '#0 (file:///C:/Users/An/AppData/Local/b.dart:1)\n#1 two\n',
        ),
      );
      await settle(tester);

      expect(printed, hasLength(2));
      expect(printed.map((event) => '$event\n').join(), readLog(disk, name));
      expect(printed.last, contains('%LOCALAPPDATA%'));
      expect(printed.last, isNot(contains('Users')));
      expect(printed.last, endsWith('#1 two'));
    });

    testWidgets('prints when the folder is missing', (tester) async {
      final printed = <String>[];
      final logger = buildLogger(
        memoryDisk(),
        TestClock(),
        folderPath: null,
        console: printed.add,
      )..start();

      logger.log(LogLevel.info, 'seen');

      expect(printed, [
        endsWith('INFO App 1.3.0+4 started'),
        endsWith('INFO seen'),
      ]);
    });

    for (final fault in [DiskFault.writeFails, DiskFault.hangs]) {
      testWidgets('prints when the folder has this fault: ${fault.name}', (
        tester,
      ) async {
        final disk = FaultyFileSystem(memoryDisk(), folder: logFolder)
          ..fault = fault;
        final printed = <String>[];
        final logger = buildLogger(disk, TestClock(), console: printed.add)
          ..start();

        logger.log(LogLevel.info, 'seen');

        expect(printed.last, endsWith('INFO seen'));
        await tester.pump(const Duration(seconds: 31));
        await settle(tester);
      });
    }

    testWidgets('the two levels are independent', (tester) async {
      final disk = memoryDisk();
      final printed = <String>[];
      final logger = buildLogger(disk, TestClock(), console: printed.add)
        ..start((file: LogThreshold.error, console: LogThreshold.debug));

      logger.log(LogLevel.debug, 'console only');
      logger.setConsoleLevel(LogThreshold.off);
      logger.log(LogLevel.error, 'file only');
      await settle(tester);

      expect(events(logLines(disk, name)), ['only']);
      expect(logLines(disk, name).last, endsWith('ERROR file only'));
      expect(printed, [
        endsWith('INFO App 1.3.0+4 started'),
        endsWith('DEBUG console only'),
      ]);
    });

    testWidgets('changing the console level writes and prints nothing', (
      tester,
    ) async {
      final disk = memoryDisk();
      final printed = <String>[];
      final logger = buildLogger(disk, TestClock(), console: printed.add)
        ..start();

      logger.setConsoleLevel(LogThreshold.debug);
      await settle(tester);

      expect(logLines(disk, name), hasLength(1));
      expect(printed, hasLength(1));
    });

    for (final level in [LogThreshold.info, LogThreshold.warning]) {
      testWidgets('prints the first line and the change of the file level as '
          'INFO, also without a folder: console at ${level.name}', (
        tester,
      ) async {
        final printed = <String>[];
        final logger = buildLogger(
          memoryDisk(),
          TestClock(),
          folderPath: null,
          console: printed.add,
        )..start((file: LogThreshold.info, console: level));

        logger.setFileLevel(LogThreshold.off);

        expect(printed, [
          if (level == LogThreshold.info) ...[
            endsWith('INFO App 1.3.0+4 started'),
            endsWith('INFO Log level changed from Info to Off'),
          ],
        ]);
      });
    }

    testWidgets('prints nothing without a console', (tester) async {
      final disk = memoryDisk();
      final printed = <String>[];
      final previous = debugPrint;
      debugPrint = (message, {wrapWidth}) => printed.add('$message');
      try {
        buildLogger(disk, TestClock())
          ..start(debug)
          ..log(LogLevel.error, 'file only');
        await settle(tester);
      } finally {
        debugPrint = previous;
      }

      expect(printed, isEmpty);
      expect(logLines(disk, name), hasLength(2));
    });

    testWidgets('a console that throws does not stop the file', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(
        disk,
        TestClock(),
        console: (_) => throw StateError('no console'),
      );

      logger
        ..log(LogLevel.info, 'held')
        ..start()
        ..log(LogLevel.info, 'later');
      logger.setFileLevel(LogThreshold.debug);
      await settle(tester);

      expect(events(logLines(disk, name)), ['held', 'later', 'Debug']);
    });
  });
}
