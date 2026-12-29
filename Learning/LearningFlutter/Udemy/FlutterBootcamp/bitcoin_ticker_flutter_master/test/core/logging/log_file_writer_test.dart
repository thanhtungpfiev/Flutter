import 'dart:async';
import 'dart:io' as io;
import 'dart:isolate';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/faulty_file_system.dart';
import '../../helpers/log_disk.dart';

/// Opens a window of the app on a folder of the real disk. Its isolate ends by
/// itself once no write is pending, so no file is left open.
void _openWindow((String, int) args) {
  final (folder, window) = args;
  AppLogger(
      fileSystem: const LocalFileSystem(),
      folderPath: folder,
      localAppDataPath: null,
      appVersion: version,
      now: () => startTime,
      gmtOffsetAt: (_) => const Duration(hours: 7),
    )
    ..start()
    ..log(LogLevel.info, 'window $window');
}

/// Completes when the window's isolate has ended.
Future<void> _openInIsolate(String folder, int window) async {
  final exit = ReceivePort();
  await Isolate.spawn(_openWindow, (folder, window), onExit: exit.sendPort);
  await exit.first;
}

void main() {
  const first = '2026-12-28_140532.log';
  const second = '2026-12-28_140532-2.log';
  const startedLine = 'App 1.3.0+4 started';
  final started = headerLineBytes(startedLine);

  group('F15 where the files are', () {
    testWidgets('creates a file named after the local time of the machine', (
      tester,
    ) async {
      final disk = memoryDisk();
      buildLogger(
        disk,
        TestClock()..offset = -const Duration(hours: 8),
      ).start();
      await settle(tester);

      expect(logNames(disk), ['2026-12-27_230532.log']);
    });

    testWidgets('starts another file for a second start in the same second', (
      tester,
    ) async {
      final disk = memoryDisk();
      buildLogger(disk, TestClock()).start();
      await settle(tester);
      final before = readLog(disk, first);

      buildLogger(disk, TestClock()).start();
      await settle(tester);

      expect(logNames(disk), [second, first]);
      expect(readLog(disk, first), before);
      expect(bareLines(disk, second).single, endsWith(startedLine));
    });

    testWidgets('numbers past a file that was deleted', (tester) async {
      final disk = memoryDisk();
      seedLog(disk, '2026-12-28_140532-4.log');

      buildLogger(disk, TestClock()).start();
      await settle(tester);

      expect(logNames(disk), contains('2026-12-28_140532-5.log'));
      expect(logNames(disk), isNot(contains(first)));
    });

    testWidgets('two loggers started at once take two names', (tester) async {
      final disk = memoryDisk();
      final clock = TestClock();

      buildLogger(disk, clock).start();
      buildLogger(FaultyFileSystem(disk, folder: logFolder), clock).start();
      await settle(tester);

      expect(logNames(disk), [second, first]);
      for (final name in logNames(disk)) {
        expect(bareLines(disk, name).single, endsWith(startedLine));
      }
    });
  });

  group('F15 on the real disk', () {
    late io.Directory temp;
    setUp(() => temp = io.Directory.systemTemp.createTempSync('ticker_log'));
    tearDown(() => temp.deleteSync(recursive: true));

    AppLogger realLogger() => AppLogger(
      fileSystem: const LocalFileSystem(),
      folderPath: '${temp.path}\\logs',
      localAppDataPath: temp.path,
      appVersion: version,
      now: () => startTime,
      gmtOffsetAt: (_) => const Duration(hours: 7),
    );

    List<io.File> files() => io.Directory('${temp.path}\\logs').existsSync()
        ? io.Directory(
            '${temp.path}\\logs',
          ).listSync().whereType<io.File>().toList()
        : [];

    // Real IO has no future to await here, so the disk is polled.
    Future<void> until(bool Function() done) async {
      final clock = Stopwatch()..start();
      while (!done()) {
        if (clock.elapsed > const Duration(seconds: 10)) {
          fail('the log was not written in 10 s');
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    // Each window is an isolate of its own: loggers of one isolate list and
    // create in turn, and would not notice a name that is not exclusive.
    test('windows opened at the same time write one file each', () async {
      const windows = 8;
      for (var round = 0; round < 10; round++) {
        final folder = '${temp.path}\\round$round';
        await Future.wait([
          for (var window = 0; window < windows; window++)
            _openInIsolate(folder, window),
        ]);

        final written = io.Directory(folder).listSync().whereType<io.File>();
        expect(written, hasLength(windows), reason: 'round $round');
        for (final file in written) {
          expect(file.readAsLinesSync(), [
            endsWith(startedLine),
            contains('window '),
          ], reason: 'round $round');
        }
      }
    });

    test('another program can read the file between writes', () async {
      final logger = realLogger()..start();
      await until(() => files().isNotEmpty && files().single.lengthSync() > 0);
      expect(files().single.readAsStringSync(), contains(startedLine));

      logger.log(LogLevel.info, 'later');
      await until(() => files().single.readAsStringSync().contains('later'));

      expect(files().single.readAsLinesSync(), hasLength(2));
    });
  });

  group('F15 a new file after midnight', () {
    testWidgets('starts a new file for the first event after midnight', (
      tester,
    ) async {
      final disk = memoryDisk();
      final clock = TestClock()..now = DateTime.utc(2026, 12, 28, 16, 59, 59);
      final logger = buildLogger(disk, clock)..start();
      await settle(tester);

      clock.now = DateTime.utc(2026, 12, 28, 17, 0, 1);
      await settle(tester);
      expect(logNames(disk), ['2026-12-28_235959.log']);

      logger.log(LogLevel.info, 'new day');
      await settle(tester);

      expect(logNames(disk), [
        '2026-12-28_235959.log',
        '2026-12-29_000001.log',
      ]);
      expect(bareLines(disk, '2026-12-29_000001.log'), [
        '2026-12-29 00:00:01.000 +07:00 INFO App 1.3.0+4, continued from '
            '2026-12-28_235959.log',
        '2026-12-29 00:00:01.000 +07:00 INFO new day',
      ]);
    });

    testWidgets(
      'keeps an event from before midnight in the old file even when written '
      'after',
      (tester) async {
        final memory = memoryDisk();
        final disk = FaultyFileSystem(memory, folder: logFolder);
        final clock = TestClock()..now = DateTime.utc(2026, 12, 28, 16, 59);
        final logger = buildLogger(disk, clock)..start();
        await settle(tester);

        disk.fault = DiskFault.writeFails;
        clock.now = DateTime.utc(2026, 12, 28, 16, 59, 59, 900);
        logger.log(LogLevel.info, 'late');
        await settle(tester);
        disk.fault = DiskFault.none;
        clock.now = DateTime.utc(2026, 12, 28, 17);
        logger.log(LogLevel.info, 'early');
        await settle(tester);

        expect(logNames(memory), [
          '2026-12-28_235900.log',
          '2026-12-29_000000.log',
        ]);
        expect(
          bareLines(memory, '2026-12-28_235900.log').last,
          '2026-12-28 23:59:59.900 +07:00 INFO late',
        );
        expect(
          logLines(memory, '2026-12-29_000000.log').last,
          endsWith('early'),
        );
      },
    );

    testWidgets('names a file first written the next day after its event', (
      tester,
    ) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.writeFails;
      final clock = TestClock()..now = DateTime.utc(2026, 12, 28, 16, 59, 59);
      final logger = buildLogger(disk, clock)..start();
      await settle(tester);

      disk.fault = DiskFault.none;
      clock.now = DateTime.utc(2026, 12, 28, 17, 30);
      logger.log(LogLevel.info, 'next day');
      await settle(tester);

      expect(logNames(memory), [
        '2026-12-28_235959.log',
        '2026-12-29_003000.log',
      ]);
      expect(
        logLines(memory, '2026-12-28_235959.log').single,
        endsWith(startedLine),
      );
    });

    testWidgets('uses the time zone of the event, also across a daylight '
        'saving change', (tester) async {
      final disk = memoryDisk();
      final change = DateTime.utc(2026, 3, 28, 22, 35);
      var now = DateTime.utc(2026, 3, 28, 22, 30);
      final logger = AppLogger(
        fileSystem: disk,
        folderPath: logFolder,
        localAppDataPath: localAppData,
        appVersion: version,
        now: () => now,
        gmtOffsetAt: (time) => Duration(hours: time.isBefore(change) ? 1 : 2),
      )..start();
      await settle(tester);

      now = DateTime.utc(2026, 3, 28, 22, 40);
      logger.log(LogLevel.info, 'summer');
      await settle(tester);

      expect(logNames(disk), [
        '2026-03-28_233000.log',
        '2026-03-29_004000.log',
      ]);
      expect(
        bareLines(disk, '2026-03-28_233000.log').single,
        startsWith('2026-03-28 23:30:00.000 +01:00'),
      );
      expect(
        bareLines(disk, '2026-03-29_004000.log').last,
        '2026-03-29 00:40:00.000 +02:00 INFO summer',
      );
    });
  });

  group('F15 at most 10 MB in a file', () {
    final filler = 'x' * (tenMb - started - infoLineBytes(''));
    const continued = 'App 1.3.0+4, continued from $first';
    final header = headerLineBytes(continued);

    /// A first file that holds more than the started line, so that an event of
    /// nearly 10 MB cannot join it.
    Future<AppLogger> usedLogger(WidgetTester tester, FileSystem disk) async {
      final logger = buildLogger(disk, TestClock())
        ..start()
        ..log(LogLevel.info, 'z' * 100);
      await settle(tester);
      return logger;
    }

    testWidgets('fills a file to exactly 10 MB, then moves on without losing '
        'or cutting an event', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();

      logInfo(logger, filler);
      logger.log(LogLevel.info, 'next');
      await settle(tester);

      expect(logNames(disk), [second, first]);
      expect(logSize(disk, first), tenMb);
      expect(readLog(disk, first), endsWith('xxx\n'));
      expect(bareLines(disk, second).last, endsWith('INFO next'));
    });

    testWidgets('names the previous file on the first line', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      logInfo(logger, filler);
      logger.log(LogLevel.info, 'next');
      await settle(tester);

      expect(bareLines(disk, second), [
        '2026-12-28 14:05:32.123 +07:00 INFO $continued',
        '2026-12-28 14:05:32.123 +07:00 INFO next',
      ]);
    });

    testWidgets('keeps an event whole when the first line and the event are '
        'exactly 10 MB', (tester) async {
      final disk = memoryDisk();
      final logger = await usedLogger(tester, disk);
      final text = 'y' * (tenMb - header - infoLineBytes(''));

      logInfo(logger, text);
      await settle(tester);

      expect(logSize(disk, second), tenMb);
      expect(bareLines(disk, second).last, endsWith(text));
    });

    testWidgets('cuts it when they are one byte over', (tester) async {
      final disk = memoryDisk();
      final logger = await usedLogger(tester, disk);

      logInfo(logger, 'y' * (tenMb - header - infoLineBytes('') + 1));
      await settle(tester);

      expect(logSize(disk, second), tenMb);
      expect(readLog(disk, second), endsWith('y [truncated]\n'));
      expect(bareLines(disk, second), hasLength(2));
    });

    testWidgets('cuts between characters, not inside one', (tester) async {
      final disk = memoryDisk();
      final logger = await usedLogger(tester, disk);

      logger.log(LogLevel.info, 'ễ' * (tenMb ~/ 3));
      await settle(tester);

      expect(logSize(disk, second), inInclusiveRange(tenMb - 2, tenMb));
      // Decoding fails on a split character.
      expect(readLog(disk, second), endsWith('ễ [truncated]\n'));
    });
  });

  group('F15 the first line of a file', () {
    testWidgets('opens the first file of a run with the started line, later '
        'files with the continued line', (tester) async {
      final disk = memoryDisk();
      final clock = TestClock();
      final logger = buildLogger(disk, clock)..start();
      await settle(tester);

      clock.now = startTime.add(const Duration(days: 1));
      logger.log(LogLevel.info, 'one');
      await settle(tester);
      clock.now = startTime.add(const Duration(days: 2));
      logger.log(LogLevel.info, 'two');
      await settle(tester);

      final names = logNames(disk);
      expect(bareLines(disk, names[0]).first, endsWith('INFO $startedLine'));
      expect(
        bareLines(disk, names[1]).first,
        endsWith('INFO App 1.3.0+4, continued from ${names[0]}'),
      );
      expect(
        bareLines(disk, names[2]).first,
        endsWith('INFO App 1.3.0+4, continued from ${names[1]}'),
      );
    });

    testWidgets('writes one started line, before the event, when log runs '
        'before start', (tester) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())
        ..log(LogLevel.info, 'early')
        ..start()
        ..start();
      logger.log(LogLevel.info, 'after');
      await settle(tester);

      expect(
        [for (final line in bareLines(disk, first)) line.substring(36)],
        [startedLine, 'early', 'after'],
      );
    });
  });

  group('F16 state of the writing', () {
    const unknown = (fileName: null, cannotWrite: false);
    const written = (fileName: first, cannotWrite: false);
    const failed = (fileName: null, cannotWrite: true);

    /// A started logger on a disk that can be broken, and what it reported.
    Future<(AppLogger, FaultyFileSystem, List<LogFileStatus>)> open(
      WidgetTester tester, {
      DiskFault fault = DiskFault.none,
    }) async {
      final disk = FaultyFileSystem(memoryDisk(), folder: logFolder)
        ..fault = fault;
      final logger = buildLogger(disk, TestClock());
      expect(logger.fileStatus, unknown);
      final seen = <LogFileStatus>[];
      logger.fileStatusChanges.listen(seen.add);
      logger.start();
      await settle(tester);
      return (logger, disk, seen);
    }

    testWidgets('names the file after a write that worked, and reports it '
        'once however many lines follow', (tester) async {
      final (logger, _, seen) = await open(tester);

      logger.log(LogLevel.info, 'one');
      await settle(tester);
      logger.log(LogLevel.info, 'two');
      await settle(tester);

      expect(logger.fileStatus, written);
      expect(seen, [written]);
    });

    testWidgets('says it cannot write after a failed write, once however many '
        'fail, and names the file again once one works', (tester) async {
      final (logger, disk, seen) = await open(tester);
      disk.fault = DiskFault.writeFails;

      logger.log(LogLevel.info, 'one');
      await settle(tester);
      logger.log(LogLevel.info, 'two');
      await settle(tester);

      expect(logger.fileStatus, failed);
      expect(seen, [written, failed]);

      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'three');
      await settle(tester);

      expect(logger.fileStatus, written);
      expect(seen, [written, failed, written]);
    });

    testWidgets('says it cannot write when a write hangs for 30 seconds', (
      tester,
    ) async {
      final (logger, disk, _) = await open(tester);
      disk.fault = DiskFault.hangs;

      logger.log(LogLevel.info, 'one');
      await tester.pump(const Duration(seconds: 29));
      expect(logger.fileStatus, written);
      await tester.pump(const Duration(seconds: 2));

      expect(logger.fileStatus, failed);
    });

    testWidgets('says it cannot write when the folder cannot be created', (
      tester,
    ) async {
      final (logger, _, _) = await open(tester, fault: DiskFault.writeFails);

      expect(logger.fileStatus, failed);
    });

    testWidgets('is always unable to write without a folder', (tester) async {
      final logger = buildLogger(memoryDisk(), TestClock(), folderPath: null)
        ..start();

      expect(logger.fileStatus, failed);
      expect(await logger.measureFiles(), isNull);
      expect(await logger.prepareFolder(), isNull);
    });

    testWidgets('does not change when a run switched off only cleans up', (
      tester,
    ) async {
      final disk = memoryDisk();
      seedLog(disk, '2026-12-28_140532.log');
      final logger = buildLogger(disk, TestClock());
      final seen = <LogFileStatus>[];
      logger.fileStatusChanges.listen(seen.add);

      logger.start((file: LogThreshold.off, console: LogThreshold.info));
      await settle(tester);

      expect(logger.fileStatus, unknown);
      expect(seen, isEmpty);
    });
  });

  group('F16 size of the logs', () {
    testWidgets('adds up the files named like a log, and nothing else', (
      tester,
    ) async {
      final disk = memoryDisk();
      seedLog(disk, '2026-12-27_100000.log', 300);
      seedLog(disk, '2026-12-28_100000-2.log', 45);
      seedLog(disk, 'notes.txt', 1000);
      seedLog(disk, '2026-12-28_100000-1.log', 1000);

      expect(await buildLogger(disk, TestClock()).measureFiles(), 345);
    });

    testWidgets('is 0 before there is a folder', (tester) async {
      expect(await buildLogger(memoryDisk(), TestClock()).measureFiles(), 0);
    });

    testWidgets('is unknown when the folder cannot be listed', (tester) async {
      // A file where the folder should be.
      final disk = memoryDisk();
      disk.file(logFolder).createSync(recursive: true);

      expect(await buildLogger(disk, TestClock()).measureFiles(), isNull);
    });

    testWidgets('is unknown after 5 seconds, and a second call waits for the '
        'same read', (tester) async {
      final memory = memoryDisk();
      seedLog(memory, '2026-12-28_100000.log', 7);
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.hangs;
      final logger = buildLogger(disk, TestClock());
      final sizes = <int?>[];

      unawaited(logger.measureFiles().then(sizes.add));
      await tester.pump(const Duration(seconds: 4));
      expect(sizes, isEmpty);
      await tester.pump(const Duration(seconds: 2));
      expect(sizes, [null]);

      unawaited(logger.measureFiles().then(sizes.add));
      disk.fault = DiskFault.none;
      // Only the first read hangs: a second one would have answered by now.
      await tester.pump(const Duration(seconds: 1));
      expect(sizes, [null]);
      disk.releaseHung();
      await settle(tester);
      expect(sizes, [null, 7]);

      // The read has returned, so the next call reads again.
      seedLog(memory, '2026-12-28_110000.log', 3);
      expect(await logger.measureFiles(), 10);
    });
  });

  group('F16 the log folder', () {
    testWidgets('is created when missing, and its real path returned', (
      tester,
    ) async {
      final disk = memoryDisk();

      expect(await buildLogger(disk, TestClock()).prepareFolder(), logFolder);
      expect(disk.directory(logFolder).existsSync(), isTrue);
    });

    testWidgets('that cannot be created counts as unable to write', (
      tester,
    ) async {
      final disk = FaultyFileSystem(memoryDisk(), folder: logFolder)
        ..fault = DiskFault.writeFails;
      final logger = buildLogger(disk, TestClock());
      final seen = <LogFileStatus>[];
      logger.fileStatusChanges.listen(seen.add);

      expect(await logger.prepareFolder(), isNull);
      await tester.pump();

      expect(seen, [(fileName: null, cannotWrite: true)]);
    });
  });
}
