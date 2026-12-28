import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/faulty_file_system.dart';
import '../../helpers/log_disk.dart';

const _mb = 1024 * 1024;

void main() {
  const first = '2026-12-28_140532.log';
  final started = headerLineBytes('App 1.3.0+4 started');

  /// Past the hung turn's limit of 30 s.
  Future<void> timeOut(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 31));
    await settle(tester);
  }

  List<String> twoADay(int days) => [
    for (var day = 1; day <= days; day++) ...[
      '2026-01-0${day}_080000.log',
      '2026-01-0${day}_090000.log',
    ],
  ];

  group('F15 keeps five days of logs', () {
    testWidgets('keeps today and the four latest days with logs before it', (
      tester,
    ) async {
      final disk = memoryDisk();
      twoADay(6).forEach((name) => seedLog(disk, name));
      // The clock was wrong once; the future is left alone.
      seedLog(disk, '2027-01-01_080000.log');

      buildLogger(disk, TestClock()).start();
      await settle(tester);

      expect(logNames(disk), [
        ...twoADay(6).skip(4),
        first,
        '2027-01-01_080000.log',
      ]);
    });

    final others = [
      'note.txt',
      '2026-01-01_080000-1.log',
      '2026-01-01_080000-02.log',
      '2026-01-01_080000.LOG',
      '2026-13-01_080000.log',
      '2026-02-30_080000.log',
      '2026-01-01_250000.log',
      '2026-01-01_080000.log.bak',
      'a2026-01-01_080000.log',
      // Too many digits for an `int`.
      '2026-01-01_080000-99999999999999999999.log',
    ];
    for (final other in others) {
      testWidgets('deletes only names of the exact form, not $other', (
        tester,
      ) async {
        final disk = memoryDisk();
        twoADay(6).forEach((name) => seedLog(disk, name));
        seedLog(disk, other);

        buildLogger(disk, TestClock()).start();
        await settle(tester);

        expect(logNames(disk), contains(other));
        expect(logNames(disk), isNot(contains('2026-01-01_080000.log')));
      });
    }

    testWidgets('leaves a folder that has the name of an old log', (
      tester,
    ) async {
      final disk = memoryDisk();
      twoADay(6).forEach((name) => seedLog(disk, name));
      disk.directory('$logFolder\\2026-01-01_100000.log').createSync();

      buildLogger(disk, TestClock()).start();
      await settle(tester);

      expect(logNames(disk), contains('2026-01-01_100000.log'));
    });

    testWidgets('applies the rule again when a new file starts', (
      tester,
    ) async {
      final disk = memoryDisk();
      twoADay(4).forEach((name) => seedLog(disk, name));
      final clock = TestClock();
      final logger = buildLogger(disk, clock)..start();
      await settle(tester);
      expect(logNames(disk), [...twoADay(4), first]);

      clock.now = startTime.add(const Duration(days: 1));
      logger.log(LogLevel.info, 'tomorrow');
      await settle(tester);

      expect(logNames(disk), [
        ...twoADay(4).skip(2),
        first,
        '2026-12-29_140532.log',
      ]);
    });
  });

  group('F15 at most 50 MB in all', () {
    const old = '2026-12-27_080000.log';
    const newer = '2026-12-27_090000.log';

    testWidgets('fills the folder to exactly 50 MB', (tester) async {
      final disk = memoryDisk();
      seedLog(disk, old, 25 * _mb);
      seedLog(disk, newer, 25 * _mb - started);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      expect(logNames(disk), [old, newer, first]);
      expect(logSize(disk, first), started);

      logger.log(LogLevel.info, 'one byte too many');
      await settle(tester);

      expect(logNames(disk), [newer, first]);
    });

    testWidgets('deletes the oldest file first, never the current one', (
      tester,
    ) async {
      final disk = memoryDisk();
      // Newer by name than the current file.
      const future = '2027-01-01_080000.log';
      seedLog(disk, future, 50 * _mb - started);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      logger.log(LogLevel.info, 'more');
      await settle(tester);

      expect(logNames(disk), [first]);
      expect(bareLines(disk, first), hasLength(2));
    });

    testWidgets('treats -10 as newer than -9', (tester) async {
      final disk = memoryDisk();
      const nine = '2026-12-27_080000-9.log';
      const ten = '2026-12-27_080000-10.log';
      seedLog(disk, nine, 25 * _mb);
      seedLog(disk, ten, 25 * _mb - started);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      logger.log(LogLevel.info, 'more');
      await settle(tester);

      expect(logNames(disk), [ten, first]);
    });

    testWidgets('skips a file that cannot be deleted', (tester) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: '$logFolder\\$old')
        ..fault = DiskFault.deleteFails;
      seedLog(memory, old, 25 * _mb);
      seedLog(memory, newer, 25 * _mb - started);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      logger.log(LogLevel.info, 'more');
      await settle(tester);

      expect(logNames(memory), [old, first]);
      expect(bareLines(memory, first).last, endsWith('more'));
    });

    testWidgets('does not write past 50 MB when nothing can be deleted', (
      tester,
    ) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.deleteFails;
      seedLog(memory, old, 50 * _mb - started);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      logger.log(LogLevel.info, 'held back');
      await settle(tester);

      expect(logSize(memory, old) + logSize(memory, first), 50 * _mb);

      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'go');
      await settle(tester);

      expect(logNames(memory), [first]);
      expect(bareLines(memory, first).skip(1), [
        endsWith('held back'),
        endsWith('go'),
      ]);
    });
  });

  group('F15 does not break the app when the disk fails', () {
    testWidgets('writes pending events once the folder can be created', (
      tester,
    ) async {
      final disk = memoryDisk();
      disk.directory(logFolder).parent.createSync(recursive: true);
      disk.file(logFolder).writeAsStringSync('in the way');
      final logger = buildLogger(disk, TestClock())..start();
      logger.log(LogLevel.info, 'waiting');
      await settle(tester);

      disk.file(logFolder).deleteSync();
      logger.log(LogLevel.info, 'now');
      await settle(tester);

      expect(
        [for (final line in bareLines(disk, first)) line.substring(36)],
        ['App 1.3.0+4 started', 'waiting', 'now'],
      );
    });

    testWidgets('neither loses nor repeats an event after a half finished '
        'write', (tester) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      disk.fault = DiskFault.writeStopsHalfway;
      logger.log(LogLevel.info, 'the first event');
      await settle(tester);
      logger.log(LogLevel.info, 'the second event');
      await settle(tester);
      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'the third event');
      await settle(tester);

      expect(logNames(memory), [first]);
      expect(
        [for (final line in bareLines(memory, first)) line.substring(36)],
        [
          'App 1.3.0+4 started',
          'the first event',
          'the second event',
          'the third event',
        ],
      );
    });

    testWidgets('keeps one started line when the very first write stops '
        'halfway', (tester) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.writeStopsHalfway;
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'next');
      await settle(tester);

      expect(
        [for (final line in bareLines(memory, first)) line.substring(36)],
        ['App 1.3.0+4 started', 'next'],
      );
    });

    testWidgets('still writes when a listed file is gone, as when another '
        'window deletes it', (tester) async {
      final memory = memoryDisk();
      seedLog(memory, '2026-12-27_080000.log');
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..vanished = '$logFolder\\2026-12-27_080000.log';

      buildLogger(disk, TestClock()).start();
      await settle(tester);

      expect(bareLines(memory, first).single, endsWith('started'));
    });

    testWidgets('starts a new file when the current one was deleted', (
      tester,
    ) async {
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      disk.file('$logFolder\\$first').deleteSync();
      logger.log(LogLevel.info, 'after');
      await settle(tester);

      // The name is free again, so the new file takes it.
      expect(logNames(disk), [first]);
      expect(bareLines(disk, first), [
        endsWith('App 1.3.0+4, continued from $first'),
        endsWith('after'),
      ]);
    });

    testWidgets('tries again in a new file after a write hangs', (
      tester,
    ) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);

      disk
        ..fault = DiskFault.hangs
        ..onlyWritesHang = true;
      logger.log(LogLevel.info, 'stuck');
      await timeOut(tester);
      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'next');
      await settle(tester);

      const second = '2026-12-28_140532-2.log';
      expect(logNames(memory), [second, first]);
      expect(bareLines(memory, first), hasLength(1));
      expect(bareLines(memory, second), [
        endsWith('App 1.3.0+4, continued from $first'),
        endsWith('stuck'),
        endsWith('next'),
      ]);

      // The hung write finishes after all: better twice than lost, and the
      // writer stays in its new file.
      disk.releaseHung();
      await settle(tester);
      logger.log(LogLevel.info, 'last');
      await settle(tester);

      expect(bareLines(memory, first).last, endsWith('stuck'));
      expect(bareLines(memory, second).last, endsWith('last'));
    });

    testWidgets('does not take the file of a late write for the previous one', (
      tester,
    ) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder);
      final clock = TestClock();
      final logger = buildLogger(disk, clock)..start();
      await settle(tester);
      disk
        ..fault = DiskFault.hangs
        ..onlyWritesHang = true;
      logger.log(LogLevel.info, 'stuck');
      await timeOut(tester);
      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'next');
      await settle(tester);

      disk.releaseHung();
      await settle(tester);
      clock.now = startTime.add(const Duration(days: 1));
      logger.log(LogLevel.info, 'tomorrow');
      await settle(tester);

      expect(
        bareLines(memory, '2026-12-29_140532.log').first,
        endsWith('continued from 2026-12-28_140532-2.log'),
      );
    });

    testWidgets('counts a hung write that finishes late toward the 50 MB', (
      tester,
    ) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder);
      const old = '2026-12-27_080000.log';
      seedLog(memory, old, 47 * _mb);
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);
      disk
        ..fault = DiskFault.hangs
        ..onlyWritesHang = true;
      logger.log(LogLevel.info, 'x' * (2 * _mb));
      await timeOut(tester);
      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'next');
      await settle(tester);

      // The 2 MB are now in two files: 51 MB in all.
      disk.releaseHung();
      await settle(tester);
      logger.log(LogLevel.info, 'last');
      await settle(tester);

      expect(logNames(memory), isNot(contains(old)));
      expect(
        logNames(memory).fold(0, (sum, name) => sum + logSize(memory, name)),
        lessThanOrEqualTo(50 * _mb),
      );
    });

    testWidgets('stops trying after three hung writes, until one returns', (
      tester,
    ) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.hangs;
      final logger = buildLogger(disk, TestClock())..start();
      for (var i = 1; i <= 3; i++) {
        logger.log(LogLevel.info, 'event $i');
        await timeOut(tester);
      }

      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'event 4');
      await settle(tester);
      expect(memory.directory(logFolder).existsSync(), isFalse);

      disk.releaseHung();
      await settle(tester);
      logger.log(LogLevel.info, 'event 5');
      await settle(tester);

      expect(
        [for (final line in bareLines(memory, first)) line.substring(36)],
        ['App 1.3.0+4 started', for (var i = 1; i <= 5; i++) 'event $i'],
      );
    });

    testWidgets('drops nothing once the disk writes again, however much comes '
        'at once', (tester) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.writeFails;
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);
      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'recovered');
      await settle(tester);

      final padding = 'x' * _mb;
      for (var i = 10; i < 22; i++) {
        logger.log(LogLevel.info, '$i $padding');
      }
      await settle(tester);

      final written = [
        for (final name in logNames(memory)) ...bareLines(memory, name),
      ];
      expect([
        for (final line in written)
          if (line.endsWith('x')) line.substring(36).split(' ').first,
      ], unorderedEquals([for (var i = 10; i < 22; i++) '$i']));
    });

    testWidgets('keeps at most 10 MB in memory while writing fails, newest '
        'first', (tester) async {
      final memory = memoryDisk();
      final disk = FaultyFileSystem(memory, folder: logFolder)
        ..fault = DiskFault.writeFails;
      final logger = buildLogger(disk, TestClock())..start();
      await settle(tester);
      final padding = 'x' * _mb;
      for (var i = 10; i < 22; i++) {
        logger.log(LogLevel.info, '$i $padding');
        await tester.pump();
      }

      disk.fault = DiskFault.none;
      logger.log(LogLevel.info, 'last');
      await settle(tester);

      final written = [
        for (final name in logNames(memory)) ...bareLines(memory, name),
      ];
      expect(
        [for (final line in written) line.substring(36).split(' ').first],
        ['App', for (var i = 13; i < 22; i++) '$i', 'last'],
      );
    });
  });

  group('F16 keeps five days of logs at Off', () {
    const off = (file: LogThreshold.off, console: LogThreshold.off);

    testWidgets('deletes old days when started at Off', (tester) async {
      final disk = memoryDisk();
      twoADay(6).forEach((name) => seedLog(disk, name));

      buildLogger(disk, TestClock()).start(off);
      await settle(tester);

      expect(logNames(disk), twoADay(6).skip(4));
    });

    testWidgets('writes at once when a level is picked while the clean up '
        'fails', (tester) async {
      // No folder yet: listing it fails.
      final disk = memoryDisk();
      final logger = buildLogger(disk, TestClock())..start(off);

      logger.setFileLevel(LogThreshold.info);
      await settle(tester);

      expect(bareLines(disk, logNames(disk).single), [
        endsWith('INFO App 1.3.0+4 started'),
        endsWith('INFO Log level changed from Off to Info'),
      ]);
    });

    testWidgets('gives up on a clean up that hangs', (tester) async {
      final disk = memoryDisk();
      twoADay(6).forEach((name) => seedLog(disk, name));
      final faulty = FaultyFileSystem(disk, folder: logFolder)
        ..fault = DiskFault.hangs;
      final logger = buildLogger(faulty, TestClock())..start(off);
      // The listing of the clean up is stuck; the disk is fine afterwards.
      faulty.fault = DiskFault.none;

      logger.setFileLevel(LogThreshold.info);
      await timeOut(tester);

      expect(logNames(disk), contains(first));
      expect(bareLines(disk, first).last, endsWith('to Info'));
      faulty.releaseHung();
      await settle(tester);
    });
  });
}
