import 'dart:io' as io;

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/storage/local_store.dart';
import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_app_logger.dart';

void main() {
  const localAppData = r'C:\Users\u\AppData\Local';
  const storePath = '$localAppData\\bitcoin_ticker\\local_store.json';
  const readFailed = CacheException(message: 'Could not read saved settings');
  const saveFailed = CacheException(message: 'Could not save settings');

  late MemoryFileSystem fileSystem;
  late FakeAppLogger logger;

  LocalStore store({String? localAppDataPath = localAppData}) => LocalStore(
    fileSystem: fileSystem,
    localAppDataPath: localAppDataPath,
    logger: logger,
  );

  void writeStore(String content) => fileSystem.file(storePath)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() {
    fileSystem = MemoryFileSystem(style: FileSystemStyle.windows);
    logger = FakeAppLogger();
  });

  Future<void> save(LocalStore target, String key, Object value) =>
      target.update((json) => json[key] = value);

  test('reads what it saved and keeps the other keys', () async {
    await save(store(), 'one', 'first');
    await save(store(), 'two', 2);

    expect(await store().read(), {'one': 'first', 'two': 2});
  });

  test('reads nothing without a file', () async {
    expect(await store().read(), isEmpty);
  });

  group('throws CacheException when the storage cannot be read because', () {
    final cases = <String, void Function()>{
      'the file is not JSON': () => writeStore('{"selected_currency": "GB'),
      'the JSON is not an object': () => writeStore('[]'),
    };
    for (final MapEntry(key: reason, value: arrange) in cases.entries) {
      test(reason, () async {
        arrange();

        await expectLater(store().read(), throwsA(readFailed));
      });
    }

    test('LOCALAPPDATA is not set', () async {
      await expectLater(
        store(localAppDataPath: null).read(),
        throwsA(readFailed),
      );
    });
  });

  group('throws CacheException when the storage cannot be written because', () {
    test('the bitcoin_ticker folder is a file', () async {
      fileSystem.file('$localAppData\\bitcoin_ticker')
        ..createSync(recursive: true)
        ..writeAsStringSync('not a folder');

      await expectLater(save(store(), 'one', 1), throwsA(saveFailed));
    });

    test('LOCALAPPDATA is not set', () async {
      await expectLater(
        save(store(localAppDataPath: null), 'one', 1),
        throwsA(saveFailed),
      );
    });
  });

  test('replaces a damaged file when saving', () async {
    writeStore('{"selected_currency": "GB');

    await save(store(), 'selected_currency', 'GBP');

    expect(await store().read(), {'selected_currency': 'GBP'});
  });

  test('keeps the file when the old content cannot be read', () async {
    var failReads = false;
    fileSystem = MemoryFileSystem(
      style: FileSystemStyle.windows,
      opHandle: (path, operation) {
        if (failReads && operation == FileSystemOp.read) {
          throw io.FileSystemException('cannot read', path);
        }
      },
    );
    final target = store();
    await save(target, 'one', 1);

    failReads = true;
    await expectLater(save(target, 'two', 2), throwsA(saveFailed));
    failReads = false;

    expect(await target.read(), {'one': 1});
  });

  test('replaces content that is not UTF-8 when saving', () async {
    fileSystem.file(storePath)
      ..createSync(recursive: true)
      ..writeAsBytesSync([0xff, 0xfe, 0x00]);

    await save(store(), 'one', 1);

    expect(await store().read(), {'one': 1});
  });

  group('takes turns', () {
    test('keeps both of two saves made at the same time', () async {
      final target = store();

      await Future.wait([save(target, 'one', 1), save(target, 'two', 2)]);

      expect(await target.read(), {'one': 1, 'two': 2});
    });

    test('reads what a save that is still running writes', () async {
      final target = store();

      final saving = save(target, 'one', 1);
      final read = target.read();

      expect(await read, {'one': 1});
      await saving;
    });

    test('saves again after a failed save', () async {
      final folder = fileSystem.file('$localAppData\\bitcoin_ticker')
        ..createSync(recursive: true);
      final target = store();
      await expectLater(save(target, 'one', 1), throwsA(saveFailed));

      folder.deleteSync();
      await save(target, 'one', 1);

      expect(await target.read(), {'one': 1});
    });
  });

  group('F15', () {
    const readMessage = 'Could not read local_store.json';
    const saveMessage = 'Could not save local_store.json';

    List<LogCall> aboveDebug() => [
      for (final event in logger.events)
        if (event.level != LogLevel.debug) event,
    ];

    /// The only thing logged above debug: a warning with [message], the
    /// original error and its stack trace.
    void expectWarning(String message, Matcher error) {
      final event = aboveDebug().single;
      expect(event.level, LogLevel.warning);
      expect(event.message, message);
      expect(event.error, error);
      expect('${event.trace}', contains('.dart'));
    }

    Matcher stateError() => isA<StateError>().having(
      (e) => e.message,
      'message',
      'LOCALAPPDATA is not set',
    );

    void failReads() => fileSystem = MemoryFileSystem(
      style: FileSystemStyle.windows,
      opHandle: (path, operation) {
        if (operation == FileSystemOp.read) {
          throw io.FileSystemException('cannot read', path);
        }
      },
    );

    final badReads = <String, (void Function(), Matcher)>{
      'not JSON': (() => writeStore('{"rates": {'), isA<FormatException>()),
      'an array': (
        () => writeStore('[]'),
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          'Not a JSON object',
        ),
      ),
      'not UTF-8': (
        () => fileSystem.file(storePath)
          ..createSync(recursive: true)
          ..writeAsBytesSync([0xff, 0xfe, 0x00]),
        isA<FormatException>(),
      ),
      'an IO error': (
        () {
          failReads();
          writeStore('{}');
        },
        isA<io.FileSystemException>(),
      ),
    };
    for (final MapEntry(key: reason, value: (arrange, error))
        in badReads.entries) {
      test('logs a failed read once as a warning: $reason', () async {
        arrange();

        await expectLater(store().read(), throwsA(readFailed));

        expect(logger.events, hasLength(1));
        expectWarning(readMessage, error);
      });
    }

    test('logs a failed read once as a warning: no variable', () async {
      await expectLater(
        store(localAppDataPath: null).read(),
        throwsA(readFailed),
      );

      expectWarning(readMessage, stateError());
    });

    test('logs a failed save once as a warning: folder is a file', () async {
      fileSystem.file('$localAppData\\bitcoin_ticker')
        ..createSync(recursive: true)
        ..writeAsStringSync('not a folder');

      await expectLater(save(store(), 'one', 1), throwsA(saveFailed));

      expectWarning(saveMessage, isA<io.FileSystemException>());
    });

    test('logs a failed save once as a warning: old file unreadable', () async {
      failReads();
      writeStore('{}');

      await expectLater(save(store(), 'one', 1), throwsA(saveFailed));

      expectWarning(saveMessage, isA<io.FileSystemException>());
    });

    test('logs a failed save once as a warning: no variable', () async {
      await expectLater(
        save(store(localAppDataPath: null), 'one', 1),
        throwsA(saveFailed),
      );

      expectWarning(saveMessage, stateError());
    });

    for (final content in ['{"selected_currency": "GB', '[]']) {
      test(
        'logs damaged content once when a save replaces it: $content',
        () async {
          writeStore(content);

          await save(store(), 'one', 1);

          expectWarning(readMessage, isA<FormatException>());
        },
      );
    }

    test('logs each read and save at debug, without prices', () async {
      // No file: nothing was read.
      await store().read();
      expect(logger.events, isEmpty);

      await save(store(), 'rates', {'BTC': 46942.5});
      await store().read();
      await save(store(), 'rates', {'BTC': 46942.5});

      expect(
        [for (final event in logger.events) (event.level, event.message)],
        [
          (LogLevel.debug, 'Saved local_store.json'),
          (LogLevel.debug, 'Read local_store.json'),
          (LogLevel.debug, 'Read local_store.json'),
          (LogLevel.debug, 'Saved local_store.json'),
        ],
      );
      expect(logger.events.map((event) => event.error), everyElement(isNull));
    });
  });

  group('on the real file system', () {
    late io.Directory temp;

    setUp(() async {
      temp = await io.Directory.systemTemp.createTemp('bitcoin_ticker_test_');
    });

    tearDown(() => temp.delete(recursive: true));

    LocalStore realStore() => LocalStore(
      fileSystem: const LocalFileSystem(),
      localAppDataPath: temp.path,
      logger: logger,
    );

    // `test`, not `testWidgets`: real IO does not complete inside the fake
    // async zone of `testWidgets`.
    test('saves and reads back on the real file system', () async {
      final target = realStore();

      expect(await target.read(), isEmpty);
      await save(target, 'selected_currency', 'SEK');

      expect(await target.read(), {'selected_currency': 'SEK'});
    });

    test('keeps both of two saves that overlap on the real disk', () async {
      final target = realStore();

      await Future.wait([save(target, 'one', 1), save(target, 'two', 2)]);

      expect(await target.read(), {'one': 1, 'two': 2});
    });
  });
}
