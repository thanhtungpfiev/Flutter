import 'dart:convert';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/faulty_file_system.dart';
import '../helpers/log_disk.dart' show withoutLocation;

/// F15 from the side of someone who opens the log folder: a real `AppLogger`
/// on a [MemoryFileSystem], with a fixed clock and GMT offset. Two loggers on
/// one disk are two openings of the app, or two windows.
void main() {
  const localAppData = r'C:\Users\An\AppData\Local';
  const folder = r'C:\Users\An\AppData\Local\bitcoin_ticker\logs';
  const version = '9.8.7';
  const mb = 1024 * 1024;
  const maxFile = 10 * mb;
  const maxTotal = 50 * mb;
  // The file of an app opened at the default [clock].
  const first = '2026-12-28_140532.log';

  final stamp = RegExp(
    r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} '
    '(DEBUG|INFO|WARNING|ERROR) ',
  );
  final stack = StackTrace.fromString(
    '#0      probeOne (package:probe/probe.dart:1:2)\n'
    '#1      probeTwo (package:probe/probe.dart:3:4)',
  );

  late MemoryFileSystem disk;
  late DateTime clock;
  late Duration offset;

  /// The moment at which a machine at [offset] shows this date and time, so
  /// that the expected text does not depend on the zone of the test machine.
  DateTime at(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
  ]) => DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
  ).subtract(offset);

  setUp(() {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    offset = const Duration(hours: 7);
    clock = at(2026, 12, 28, 14, 5, 32, 123);
  });

  AppLogger logger({
    FileSystem? fileSystem,
    String? folderPath = folder,
    String? localAppDataPath = localAppData,
    Duration stuckAfter = const Duration(seconds: 30),
  }) => AppLogger(
    fileSystem: fileSystem ?? disk,
    folderPath: folderPath,
    localAppDataPath: localAppDataPath,
    appVersion: version,
    now: () => clock,
    gmtOffsetAt: (_) => offset,
    stuckAfter: stuckAfter,
  );

  /// One second of the test's time: F15 allows no more for an event to reach
  /// the file.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  Future<AppLogger> openApp(
    WidgetTester tester, {
    FileSystem? fileSystem,
    Duration stuckAfter = const Duration(seconds: 30),
  }) async {
    final app = logger(fileSystem: fileSystem, stuckAfter: stuckAfter)..start();
    await settle(tester);
    return app;
  }

  File fileNamed(String name) => disk.file('$folder\\$name');

  List<String> names() {
    final directory = disk.directory(folder);
    if (!directory.existsSync()) return [];
    return [
      for (final entity in directory.listSync())
        if (entity is File) entity.basename,
    ]..sort();
  }

  /// Names of the log files, the one created first at the front.
  List<String> logNames() {
    final pattern = RegExp(r'^(\d{4}-\d{2}-\d{2}_\d{6})(?:-(\d+))?\.log$');
    final found =
        [
          for (final name in names())
            if (pattern.firstMatch(name) case final match?)
              (name, match.group(1)!, int.parse(match.group(2) ?? '1')),
        ]..sort((a, b) {
          final byTime = a.$2.compareTo(b.$2);
          return byTime != 0 ? byTime : a.$3.compareTo(b.$3);
        });
    return [for (final file in found) file.$1];
  }

  String read(String name) => fileNamed(name).readAsStringSync();

  /// Without the location of each event (F17).
  List<String> lines(String name) =>
      const LineSplitter().convert(withoutLocation(read(name)));

  List<String> allLines() => [for (final name in logNames()) ...lines(name)];

  int sizeOf(String name) => fileNamed(name).lengthSync();

  int totalLogBytes() => logNames().fold(0, (sum, name) => sum + sizeOf(name));

  /// The only line that ends with [message], checked to start an event.
  String lineOf(String message) {
    final found = allLines().where((line) => line.endsWith(message)).toList();
    expect(found, hasLength(1), reason: 'lines ending with "$message"');
    expect(found.single, matches(stamp));
    return found.single;
  }

  void seed(String name, {int bytes = 3}) {
    fileNamed(name)
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(bytes, 0x78));
  }

  Matcher header(String rest) => matches(
    RegExp(
      r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} INFO +'
      '${RegExp.escape(rest)}\$',
    ),
  );

  Matcher continuedFrom(String name) =>
      header('App $version, continued from $name');

  group('F15 where the log is kept', () {
    testWidgets('creates the folder and one file named after the time the app '
        'opened, whose first line is the version', (tester) async {
      await openApp(tester);

      expect(names(), [first]);
      expect(lines(first).first, header('App $version started'));
      expect(
        lines(first).first,
        startsWith('2026-12-28 14:05:32.123 +07:00 INFO'),
      );
    });

    testWidgets('pads every part of the file name to its width', (
      tester,
    ) async {
      clock = at(2026, 1, 5, 7, 8, 9, 4);

      await openApp(tester);

      expect(names(), ['2026-01-05_070809.log']);
      expect(
        lines('2026-01-05_070809.log').first,
        startsWith('2026-01-05 07:08:09.004 +07:00 INFO'),
      );
    });

    testWidgets('writes the file as UTF-8', (tester) async {
      final app = await openApp(tester);

      app.log(LogLevel.info, 'Lỗi tải giá ở Đà Nẵng');
      await settle(tester);

      expect(
        utf8.decode(fileNamed(first).readAsBytesSync()),
        contains('Lỗi tải giá ở Đà Nẵng'),
      );
    });

    testWidgets('a later opening gets its own file and leaves the earlier one '
        'as it was', (tester) async {
      await openApp(tester);
      final before = read(first);

      clock = at(2026, 12, 28, 15);
      await openApp(tester);

      expect(logNames(), [first, '2026-12-28_150000.log']);
      expect(read(first), before);
      expect(
        lines('2026-12-28_150000.log').first,
        header('App $version started'),
      );
    });

    testWidgets('openings within the same second add -2 and -3 and never write '
        'into an existing file', (tester) async {
      seed(first);

      await openApp(tester);
      final second = read('2026-12-28_140532-2.log');
      await openApp(tester);

      expect(logNames(), [
        first,
        '2026-12-28_140532-2.log',
        '2026-12-28_140532-3.log',
      ]);
      expect(read(first), 'xxx');
      expect(read('2026-12-28_140532-2.log'), second);
    });

    testWidgets('two windows opened at the same moment each write their own '
        'file', (tester) async {
      final one = logger();
      final two = logger();
      one.start();
      two.start();
      one.log(LogLevel.info, 'from window one');
      two.log(LogLevel.info, 'from window two');
      await settle(tester);

      expect(logNames(), [first, '2026-12-28_140532-2.log']);
      final contents = [for (final name in logNames()) read(name)];
      for (final message in ['from window one', 'from window two']) {
        expect(contents.where((c) => c.contains(message)), hasLength(1));
      }
      for (final content in contents) {
        expect(
          content.contains('from window one'),
          isNot(content.contains('from window two')),
        );
        expect(
          const LineSplitter().convert(content).first,
          header('App $version started'),
        );
      }
    });
  });

  group('F15 line format', () {
    const offsets = {
      '+07:00': Duration(hours: 7),
      '-03:30': Duration(hours: -3, minutes: -30),
      '+05:45': Duration(hours: 5, minutes: 45),
      '+00:00': Duration.zero,
    };

    for (final MapEntry(key: text, value: value) in offsets.entries) {
      testWidgets('starts each event with date, milliseconds, GMT offset $text '
          'and level', (tester) async {
        offset = value;
        clock = at(2026, 12, 28, 14, 5, 32, 123);
        final app = await openApp(tester);

        app
          ..log(LogLevel.info, 'an info event')
          ..log(LogLevel.warning, 'a warning event')
          ..log(LogLevel.error, 'an error event');
        await settle(tester);

        const time = '2026-12-28 14:05:32.123';
        expect(lines(first).skip(1), [
          matches('^${RegExp.escape('$time $text')} INFO +an info event\$'),
          matches(
            '^${RegExp.escape('$time $text')} WARNING +a warning event\$',
          ),
          matches('^${RegExp.escape('$time $text')} ERROR +an error event\$'),
        ]);
      });
    }

    testWidgets('leaves DEBUG events out', (tester) async {
      final app = await openApp(tester);

      app
        ..log(LogLevel.debug, 'a debug event')
        ..log(LogLevel.info, 'an info event');
      await settle(tester);

      expect(read(first), isNot(contains('a debug event')));
      expect(read(first), isNot(contains('DEBUG')));
      expect(read(first), contains('an info event'));
    });

    testWidgets('keeps events in the order they happened, stamped with that '
        'time, and has them in the file within one second', (tester) async {
      final app = await openApp(tester);

      for (var i = 0; i < 40; i++) {
        clock = at(2026, 12, 28, 14, 6, 0, i);
        app.log(LogLevel.info, 'event number $i.');
      }
      clock = at(2026, 12, 28, 18);
      await settle(tester);

      final events = lines(first).skip(1).toList();
      expect(events, hasLength(40));
      for (var i = 0; i < 40; i++) {
        final millis = '$i'.padLeft(3, '0');
        expect(events[i], startsWith('2026-12-28 14:06:00.$millis +07:00'));
        expect(events[i], endsWith('event number $i.'));
      }
    });

    testWidgets('puts the stack trace on the lines right after the error', (
      tester,
    ) async {
      final app = await openApp(tester);

      app
        ..log(
          LogLevel.error,
          'request broke',
          error: const FormatException('unexpected character'),
          stackTrace: stack,
        )
        ..log(LogLevel.info, 'the next event');
      await settle(tester);

      final all = lines(first);
      final event = all.indexWhere((line) => line.contains('request broke'));
      final next = all.indexWhere((line) => line.endsWith('the next event'));
      final frame = all.indexWhere((line) => line.contains('probeOne'));
      expect(all[event], matches(stamp));
      expect(
        all.sublist(event, frame).join('\n'),
        contains('unexpected character'),
      );
      expect(frame, greaterThan(event));
      expect(all[frame + 1], contains('probeTwo'));
      expect(next, greaterThan(frame + 1));
      // Nothing between the error and its frames starts another event.
      expect(all.sublist(event + 1, next).where(stamp.hasMatch), isEmpty);
    });
  });

  group('F15 new file at midnight', () {
    testWidgets('puts the events of each day in their own file, the new one '
        'naming the previous', (tester) async {
      clock = at(2026, 12, 28, 23, 59, 50);
      final app = await openApp(tester);

      // No waiting between the two: they are still queued together.
      clock = at(2026, 12, 28, 23, 59, 59, 999);
      app.log(LogLevel.info, 'last of the day');
      clock = at(2026, 12, 29);
      app.log(LogLevel.info, 'first of the next day');
      await settle(tester);

      const old = '2026-12-28_235950.log';
      const next = '2026-12-29_000000.log';
      expect(logNames(), [old, next]);
      expect(lines(old), everyElement(startsWith('2026-12-28 ')));
      expect(lines(old).last, endsWith('last of the day'));
      expect(lines(next), everyElement(startsWith('2026-12-29 ')));
      expect(lines(next).first, continuedFrom(old));
      expect(lines(next).last, endsWith('first of the next day'));
    });

    testWidgets('starts a file on each day with an event, however long after '
        'midnight it comes', (tester) async {
      final app = await openApp(tester);

      clock = at(2026, 12, 29, 8, 15);
      app.log(LogLevel.info, 'next morning');
      await settle(tester);
      clock = at(2027, 1, 3, 9);
      app.log(LogLevel.info, 'next year');
      await settle(tester);

      const second = '2026-12-29_081500.log';
      const third = '2027-01-03_090000.log';
      expect(logNames(), [first, second, third]);
      expect(lines(second).first, continuedFrom(first));
      expect(lines(third).first, continuedFrom(second));
      expect(lines(second).last, endsWith('next morning'));
      expect(lines(third).last, endsWith('next year'));
    });
  });

  group('F15 new file at 10 MB', () {
    /// Fills [first] with events until it has exactly [target] bytes.
    Future<void> fillTo(WidgetTester tester, AppLogger app, int target) async {
      final chunk = 'x' * mb;
      while (sizeOf(first) < target - 2 * mb) {
        app.log(LogLevel.info, chunk);
        await settle(tester);
      }
      // What a line costs on top of its message.
      final before = sizeOf(first);
      app.log(LogLevel.info, 'p');
      await settle(tester);
      final overhead = sizeOf(first) - before - 1;
      app.log(LogLevel.info, 'y' * (target - sizeOf(first) - overhead));
      await settle(tester);
      expect(sizeOf(first), target);
      expect(logNames(), [first]);
    }

    const second = '2026-12-28_140532-2.log';

    testWidgets('keeps the event that makes the file exactly 10 MB, and puts '
        'the next one in a new file', (tester) async {
      final app = await openApp(tester);
      await fillTo(tester, app, maxFile);

      app.log(LogLevel.info, 'one more');
      await settle(tester);

      expect(logNames(), [first, second]);
      expect(sizeOf(first), maxFile);
      expect(lines(second).first, continuedFrom(first));
      expect(lines(second), hasLength(2));
      expect(lines(second).last, endsWith('one more'));
    });

    testWidgets('moves an event that does not fit, with its whole stack trace, '
        'into the new file', (tester) async {
      final app = await openApp(tester);
      await fillTo(tester, app, maxFile - 60);
      final size = sizeOf(first);

      app.log(LogLevel.error, 'does not fit here', stackTrace: stack);
      await settle(tester);

      expect(logNames(), [first, second]);
      expect(sizeOf(first), size);
      final next = lines(second);
      expect(next.first, continuedFrom(first));
      expect(next[1], contains('does not fit here'));
      expect(next[1], matches(stamp));
      expect(next.join('\n'), contains('probeOne'));
      expect(next.join('\n'), contains('probeTwo'));
    });

    testWidgets('counts bytes, not characters, and loses or cuts no event on '
        'the way', (tester) async {
      final app = await openApp(tester);
      // Two bytes a character: about 2 MB an event.
      final payload = 'đ' * mb;

      for (var i = 0; i < 8; i++) {
        app.log(LogLevel.info, 'E$i $payload');
      }
      await settle(tester);

      expect(logNames().length, greaterThan(1));
      for (final name in logNames()) {
        expect(sizeOf(name), lessThanOrEqualTo(maxFile), reason: name);
      }
      final events = [
        for (final line in allLines())
          if (line.endsWith(payload))
            line.substring(line.length - payload.length - 3).trim(),
      ];
      expect(
        [for (final event in events) event.substring(0, 2)],
        [for (var i = 0; i < 8; i++) 'E$i'],
      );
      for (var i = 1; i < logNames().length; i++) {
        expect(lines(logNames()[i]).first, continuedFrom(logNames()[i - 1]));
      }
    });

    testWidgets('cuts an event too big for any file, marks it, and goes on '
        'logging', (tester) async {
      final app = await openApp(tester);

      app
        ..log(LogLevel.error, 'z' * (maxFile + mb))
        ..log(LogLevel.info, 'still here');
      await settle(tester);

      for (final name in logNames()) {
        expect(sizeOf(name), lessThanOrEqualTo(maxFile), reason: name);
      }
      expect(
        allLines().where((line) => line.endsWith(' [truncated]')),
        hasLength(1),
      );
      lineOf('still here');
    });
  });

  group('F15 keeps 5 days', () {
    testWidgets('keeps today and the 4 latest days with a log when the app '
        'opens, and leaves other files alone', (tester) async {
      for (var day = 1; day <= 6; day++) {
        seed('2026-01-0${day}_080000.log');
        seed('2026-01-0${day}_090000.log');
      }
      seed('note.txt');

      await openApp(tester);

      expect(names(), [
        for (var day = 3; day <= 6; day++) ...[
          '2026-01-0${day}_080000.log',
          '2026-01-0${day}_090000.log',
        ],
        first,
        'note.txt',
      ]);
    });

    testWidgets('counts days that have a log, however far apart, and does not '
        'count today among the four', (tester) async {
      const kept = [
        '2025-07-15_080000.log',
        '2026-01-02_080000.log',
        '2026-05-05_080000.log',
        '2026-11-30_080000.log',
        '2026-12-28_070000.log',
        '2026-12-28_070000-2.log',
        '2026-12-28_080000.log',
      ];
      for (final name in kept) {
        seed(name);
      }
      seed('2025-03-01_080000.log');
      seed('2025-03-01_080000-2.log');

      await openApp(tester);

      expect(logNames(), [...kept, first]);
    });

    testWidgets('deletes only files named like a log', (tester) async {
      const others = [
        '2020-01-01.log',
        '2020-01-01_0800.log',
        '2020-01-01_080000.log.bak',
        '2020-01-01_080000.txt',
        '2020-01-01_080000-a.log',
        'app_2020-01-01_080000.log',
        'debug.log',
      ];
      for (final name in others) {
        seed(name);
      }
      seed('2020-01-01_080000.log');
      for (var day = 1; day <= 4; day++) {
        seed('2026-01-0${day}_080000.log');
      }

      await openApp(tester);

      expect(names(), containsAll(others));
      expect(names(), isNot(contains('2020-01-01_080000.log')));
    });

    testWidgets('drops the oldest day when midnight starts a new file', (
      tester,
    ) async {
      for (var day = 24; day <= 27; day++) {
        seed('2026-12-${day}_080000.log');
      }
      final app = await openApp(tester);
      expect(logNames(), hasLength(5));

      clock = at(2026, 12, 29);
      app.log(LogLevel.info, 'a new day');
      await settle(tester);

      expect(logNames(), [
        '2026-12-25_080000.log',
        '2026-12-26_080000.log',
        '2026-12-27_080000.log',
        first,
        '2026-12-29_000000.log',
      ]);
    });

    testWidgets('deletes old days again when the size starts a new file', (
      tester,
    ) async {
      final app = await openApp(tester);
      for (var day = 1; day <= 5; day++) {
        seed('2026-01-0${day}_080000.log');
      }

      for (var i = 0; i < 11; i++) {
        app.log(LogLevel.info, 'x' * mb);
      }
      await settle(tester);

      expect(names(), isNot(contains('2026-01-01_080000.log')));
      expect(names(), contains('2026-01-02_080000.log'));
    });
  });

  group('F15 at most 50 MB in total', () {
    /// Bytes of the file of an app that has only just opened.
    Future<int> openingBytes(WidgetTester tester) async {
      final other = MemoryFileSystem(style: FileSystemStyle.windows);
      await openApp(tester, fileSystem: other);
      return other.file('$folder\\$first').lengthSync();
    }

    /// Four earlier days of 10 MB and one file of today of [today] bytes.
    void seedDays(int today) {
      for (var day = 24; day <= 27; day++) {
        seed('2026-12-${day}_080000.log', bytes: maxFile);
      }
      seed('2026-12-28_090000.log', bytes: today);
    }

    const seeded = [
      '2026-12-24_080000.log',
      '2026-12-25_080000.log',
      '2026-12-26_080000.log',
      '2026-12-27_080000.log',
      '2026-12-28_090000.log',
    ];

    testWidgets('deletes nothing when the total is exactly 50 MB', (
      tester,
    ) async {
      seedDays(maxFile - await openingBytes(tester));

      await openApp(tester);

      expect(logNames(), [...seeded, first]);
      expect(totalLogBytes(), maxTotal);
    });

    testWidgets(
      'deletes the oldest file when the total would be one byte over',
      (tester) async {
        seedDays(maxFile - await openingBytes(tester) + 1);

        await openApp(tester);

        expect(logNames(), [...seeded.skip(1), first]);
        expect(totalLogBytes(), lessThanOrEqualTo(maxTotal));
        expect(lines(first).first, header('App $version started'));
      },
    );

    testWidgets('stops deleting as soon as the total is back to 50 MB', (
      tester,
    ) async {
      seedDays(maxFile - await openingBytes(tester));
      // One byte too many, in the oldest file.
      seed('2026-12-24_070000.log', bytes: 1);

      await openApp(tester);

      expect(logNames(), [...seeded, first]);
      expect(totalLogBytes(), maxTotal);
    });

    testWidgets(
      'deletes the oldest file when an event written while open would '
      'pass 50 MB',
      (tester) async {
        seedDays(maxFile - await openingBytes(tester));
        final app = await openApp(tester);

        app.log(LogLevel.info, 'over the limit');
        await settle(tester);

        expect(logNames(), [...seeded.skip(1), first]);
        expect(totalLogBytes(), lessThanOrEqualTo(maxTotal));
        lineOf('over the limit');
      },
    );

    testWidgets('deletes files of the same second in the order they were made: '
        'no suffix first, -10 after -2', (tester) async {
      const base = '2026-12-28_080000';
      final made = ['$base.log', for (var i = 2; i <= 11; i++) '$base-$i.log'];
      // 55 MB: the two made first have to go.
      for (final name in made) {
        seed(name, bytes: 5 * mb);
      }

      await openApp(tester);

      expect(logNames(), [...made.skip(2), first]);
    });

    testWidgets('takes -9 for older than -10', (tester) async {
      seed('2026-12-28_080000-9.log', bytes: 25 * mb);
      seed('2026-12-28_080000-10.log', bytes: 25 * mb);

      await openApp(tester);

      expect(logNames(), ['2026-12-28_080000-10.log', first]);
    });

    testWidgets('does not count files that are not logs', (tester) async {
      seed('note.txt', bytes: 60 * mb);
      seed('2026-12-27_080000.log', bytes: 10 * mb);

      await openApp(tester);

      expect(names(), ['2026-12-27_080000.log', first, 'note.txt']);
    });

    testWidgets('stays within 50 MB while one window writes far more than '
        'that', (tester) async {
      final app = await openApp(tester);
      final payload = 'x' * mb;

      for (var i = 0; i < 65; i++) {
        // A later second each time, so no file takes a deleted name.
        clock = clock.add(const Duration(seconds: 1));
        app.log(LogLevel.info, 'E$i. $payload');
        await settle(tester);
        expect(totalLogBytes(), lessThanOrEqualTo(maxTotal), reason: 'E$i');
      }

      expect(logNames(), isNot(contains(first)));
      expect(read(logNames().last), contains('E64. '));
    });
  });

  group('F15 hides the path of %LOCALAPPDATA%', () {
    const spellings = {
      'as Windows writes it': r'C:\Users\An\AppData\Local',
      'with forward slashes': 'C:/Users/An/AppData/Local',
      'in a file URI': 'file:///C:/Users/An/AppData/Local',
      'in another letter case': r'c:\users\an\appdata\local',
    };

    for (final MapEntry(key: description, value: path) in spellings.entries) {
      testWidgets(
        'in the message, the error and the stack trace, $description',
        (tester) async {
          final app = await openApp(tester);

          app.log(
            LogLevel.error,
            'cannot open $path/in-message',
            error: FileSystemException('denied', '$path/in-error'),
            stackTrace: StackTrace.fromString('#0      f ($path/in-stack:1:1)'),
          );
          await settle(tester);

          final content = read(first);
          expect(content.toLowerCase(), isNot(contains(r'users\an')));
          expect(content.toLowerCase(), isNot(contains('users/an')));
          for (final place in ['in-message', 'in-error', 'in-stack']) {
            expect(content, contains('%LOCALAPPDATA%/$place'));
          }
        },
      );
    }

    testWidgets('every time it appears, keeping the rest of the path', (
      tester,
    ) async {
      final app = await openApp(tester);
      const file = '$localAppData\\bitcoin_ticker\\local_store.json';

      app.log(LogLevel.warning, 'copy $file to $file');
      await settle(tester);

      expect(
        read(first),
        contains(
          r'copy %LOCALAPPDATA%\bitcoin_ticker\local_store.json to '
          r'%LOCALAPPDATA%\bitcoin_ticker\local_store.json',
        ),
      );
    });
  });

  group('F15 a broken log never throws and is tried again', () {
    late FaultyFileSystem faulty;

    setUp(() => faulty = FaultyFileSystem(disk, folder: folder));

    for (final fault in [DiskFault.writeFails, DiskFault.writeStopsHalfway]) {
      testWidgets('after ${fault.name} while the app is open', (tester) async {
        final app = await openApp(tester, fileSystem: faulty);

        faulty.fault = fault;
        app.log(LogLevel.error, 'while the disk is broken');
        await settle(tester);
        faulty.fault = DiskFault.none;
        app.log(LogLevel.info, 'after recovery');
        await settle(tester);

        lineOf('after recovery');
        // No event is glued to the end of a half written one: a date and a
        // time appear only at the start of a line.
        final glued = RegExp(r'.\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}');
        expect(allLines().where(glued.hasMatch), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('when nothing could be written at the opening, the file made '
        'later still begins with the version', (tester) async {
      faulty.fault = DiskFault.writeFails;
      final app = await openApp(tester, fileSystem: faulty);

      faulty.fault = DiskFault.none;
      app.log(LogLevel.info, 'after recovery');
      await settle(tester);

      lineOf('after recovery');
      final name = logNames().singleWhere(
        (name) => read(name).contains('after recovery'),
      );
      expect(lines(name).first, matches(stamp));
      expect(lines(name).first, contains('App $version'));
    });

    for (final (description, fromStart) in [
      ('from the opening', true),
      ('while the app is open', false),
    ]) {
      testWidgets('after writes that hang $description', (tester) async {
        const stuckAfter = Duration(seconds: 2);
        if (fromStart) faulty.fault = DiskFault.hangs;
        final app = await openApp(
          tester,
          fileSystem: faulty,
          stuckAfter: stuckAfter,
        );

        faulty.fault = DiskFault.hangs;
        app.log(LogLevel.error, 'while the disk hangs');
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        faulty.fault = DiskFault.none;
        app.log(LogLevel.info, 'after recovery');
        await settle(tester);

        lineOf('after recovery');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'when old files cannot be deleted: events are still written and '
      'the next opening deletes them',
      (tester) async {
        for (var day = 1; day <= 6; day++) {
          seed('2026-01-0${day}_080000.log');
        }
        faulty.fault = DiskFault.deleteFails;

        final app = await openApp(tester, fileSystem: faulty);
        app.log(LogLevel.info, 'still written');
        await settle(tester);

        lineOf('still written');
        expect(names(), contains('2026-01-01_080000.log'));

        faulty.fault = DiskFault.none;
        clock = at(2026, 12, 28, 15);
        await openApp(tester, fileSystem: faulty);

        expect(names(), isNot(contains('2026-01-01_080000.log')));
      },
    );

    testWidgets('when the folder cannot be created, then can', (tester) async {
      disk.file(folder).createSync(recursive: true);

      final app = await openApp(tester);
      app.log(LogLevel.error, 'nowhere to go');
      await settle(tester);
      expect(disk.file(folder).existsSync(), isTrue);

      disk.file(folder).deleteSync();
      app.log(LogLevel.info, 'after recovery');
      await settle(tester);

      lineOf('after recovery');
      expect(lines(logNames().last).first, contains('App $version'));
    });

    testWidgets('when the folder is deleted while the app is open', (
      tester,
    ) async {
      final app = await openApp(tester);
      disk.directory(folder).deleteSync(recursive: true);

      app.log(LogLevel.info, 'after the folder went');
      await settle(tester);

      lineOf('after the folder went');
      expect(lines(logNames().first).first, contains('App $version'));
    });

    testWidgets('when there is no LOCALAPPDATA: writes nothing', (
      tester,
    ) async {
      final app = logger(folderPath: null, localAppDataPath: null)..start();

      app.log(
        LogLevel.error,
        'nowhere to go',
        error: StateError('boom'),
        stackTrace: stack,
      );
      await settle(tester);

      expect(disk.directory(folder).existsSync(), isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
