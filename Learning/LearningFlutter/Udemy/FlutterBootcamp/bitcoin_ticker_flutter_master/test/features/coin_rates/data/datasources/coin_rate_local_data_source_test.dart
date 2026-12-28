import 'dart:io' as io;

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

typedef LogCall = ({
  LogLevel level,
  String message,
  Object? error,
  StackTrace? trace,
});

/// Keeps what was logged.
class FakeAppLogger implements AppLogger {
  final events = <LogCall>[];

  @override
  void start() {}

  @override
  void log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => events.add((
    level: level,
    message: message,
    error: error,
    trace: stackTrace,
  ));
}

void main() {
  const localAppData = r'C:\Users\u\AppData\Local';
  const storePath = '$localAppData\\bitcoin_ticker\\local_store.json';
  const readFailed = CacheException(message: 'Could not read saved settings');
  const saveFailed = CacheException(message: 'Could not save settings');

  const cryptos = ['BTC', 'ETH'];
  CoinRatesSnapshotModel snapshot(String currency, double btc) =>
      CoinRatesSnapshotModel(
        rates: [
          CoinRateModel(crypto: 'BTC', currency: currency, rate: btc),
          CoinRateModel(crypto: 'ETH', currency: currency, rate: 1466),
        ],
        loadedAt: DateTime.utc(2026, 12, 24, 7, 5),
      );
  final usd = snapshot('USD', 46942.5);
  final gbp = snapshot('GBP', 35000.25);

  late MemoryFileSystem fileSystem;
  late FakeAppLogger logger;

  CoinRateLocalDataSourceImpl dataSource({
    String? localAppDataPath = localAppData,
  }) => CoinRateLocalDataSourceImpl(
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

  test('returns the currency it saved', () async {
    await dataSource().saveSelectedCurrency('GBP');

    expect(await dataSource().getSelectedCurrency(), 'GBP');
  });

  test('returns null when no currency is saved', () async {
    expect(await dataSource().getSelectedCurrency(), isNull);
  });

  test('returns null when the saved value is not a string', () async {
    writeStore('{"selected_currency": 42}');

    expect(await dataSource().getSelectedCurrency(), isNull);
  });

  group('throws CacheException when the storage cannot be read because', () {
    final cases = <String, void Function()>{
      'the file is not JSON': () => writeStore('{"selected_currency": "GB'),
      'the JSON is not an object': () => writeStore('[]'),
    };
    for (final MapEntry(key: reason, value: arrange) in cases.entries) {
      test(reason, () async {
        arrange();

        await expectLater(
          dataSource().getSelectedCurrency(),
          throwsA(readFailed),
        );
      });
    }

    test('LOCALAPPDATA is not set', () async {
      await expectLater(
        dataSource(localAppDataPath: null).getSelectedCurrency(),
        throwsA(readFailed),
      );
    });
  });

  group('throws CacheException when the storage cannot be written because', () {
    test('the bitcoin_ticker folder is a file', () async {
      fileSystem.file('$localAppData\\bitcoin_ticker')
        ..createSync(recursive: true)
        ..writeAsStringSync('not a folder');

      await expectLater(
        dataSource().saveSelectedCurrency('GBP'),
        throwsA(saveFailed),
      );
    });

    test('LOCALAPPDATA is not set', () async {
      await expectLater(
        dataSource(localAppDataPath: null).saveSelectedCurrency('GBP'),
        throwsA(saveFailed),
      );
    });
  });

  test('replaces a damaged file when saving', () async {
    writeStore('{"selected_currency": "GB');

    await dataSource().saveSelectedCurrency('GBP');

    expect(await dataSource().getSelectedCurrency(), 'GBP');
  });

  Future<CoinRatesSnapshotModel?> savedRates(
    CoinRateLocalDataSource local,
    String currency,
  ) => local.getSavedRates(cryptos: cryptos, currency: currency);

  test('returns the prices it saved with their time', () async {
    await dataSource().saveRates(usd, currency: 'USD');

    expect(await savedRates(dataSource(), 'USD'), usd);
  });

  test('returns null for a currency that was never saved', () async {
    expect(await savedRates(dataSource(), 'USD'), isNull);

    await dataSource().saveRates(usd, currency: 'USD');

    expect(await savedRates(dataSource(), 'GBP'), isNull);
  });

  test('returns null when rates is not an object', () async {
    writeStore('{"rates": [1]}');

    expect(await savedRates(dataSource(), 'USD'), isNull);
  });

  group('throws CacheException when saved prices cannot be read because', () {
    test('the file is not JSON', () async {
      writeStore('{"rates": {');

      await expectLater(savedRates(dataSource(), 'USD'), throwsA(readFailed));
    });

    test('LOCALAPPDATA is not set', () async {
      await expectLater(
        savedRates(dataSource(localAppDataPath: null), 'USD'),
        throwsA(readFailed),
      );
    });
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
    final local = dataSource();
    await local.saveSelectedCurrency('GBP');

    failReads = true;
    await expectLater(
      local.saveRates(usd, currency: 'USD'),
      throwsA(saveFailed),
    );
    failReads = false;

    expect(await local.getSelectedCurrency(), 'GBP');
  });

  test('replaces content that is not UTF-8 when saving', () async {
    fileSystem.file(storePath)
      ..createSync(recursive: true)
      ..writeAsBytesSync([0xff, 0xfe, 0x00]);

    await dataSource().saveSelectedCurrency('GBP');

    expect(await dataSource().getSelectedCurrency(), 'GBP');
  });

  test('replaces rates that is not an object and keeps the currency', () async {
    writeStore('{"selected_currency": "GBP", "rates": 7}');

    await dataSource().saveRates(usd, currency: 'USD');

    expect(await savedRates(dataSource(), 'USD'), usd);
    expect(await dataSource().getSelectedCurrency(), 'GBP');
  });

  group('takes turns', () {
    for (final currencyFirst in [true, false]) {
      test('keeps both when the currency and prices are saved at the same '
          'time, ${currencyFirst ? 'currency' : 'prices'} first', () async {
        final local = dataSource();
        final saves = [
          () => local.saveSelectedCurrency('GBP'),
          () => local.saveRates(usd, currency: 'USD'),
        ];

        await Future.wait([
          for (final save in currencyFirst ? saves : saves.reversed) save(),
        ]);

        expect(await local.getSelectedCurrency(), 'GBP');
        expect(await savedRates(local, 'USD'), usd);
      });
    }

    test('keeps the prices of two currencies saved at the same time', () async {
      final local = dataSource();

      await Future.wait([
        local.saveRates(usd, currency: 'USD'),
        local.saveRates(gbp, currency: 'GBP'),
      ]);

      expect(await savedRates(local, 'USD'), usd);
      expect(await savedRates(local, 'GBP'), gbp);
    });

    test('reads the prices of a save that is still running', () async {
      final local = dataSource();

      final save = local.saveRates(usd, currency: 'USD');
      final read = savedRates(local, 'USD');

      expect(await read, usd);
      await save;
    });

    test('reads the currency of a save that is still running', () async {
      final local = dataSource();

      final save = local.saveSelectedCurrency('GBP');
      final read = local.getSelectedCurrency();

      expect(await read, 'GBP');
      await save;
    });

    test('saves again after a failed save', () async {
      final folder = fileSystem.file('$localAppData\\bitcoin_ticker')
        ..createSync(recursive: true);
      final local = dataSource();
      await expectLater(
        local.saveRates(usd, currency: 'USD'),
        throwsA(saveFailed),
      );

      folder.deleteSync();
      await local.saveRates(usd, currency: 'USD');

      expect(await savedRates(local, 'USD'), usd);
    });
  });

  group('F15', () {
    const readMessage = 'Could not read local_store.json';
    const saveMessage = 'Could not save local_store.json';

    /// The only thing logged: a warning with [message], the original error and
    /// its stack trace.
    void expectWarning(String message, Matcher error) {
      final event = logger.events.single;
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

        await expectLater(
          dataSource().getSelectedCurrency(),
          throwsA(readFailed),
        );

        expectWarning(readMessage, error);
      });
    }

    test('logs a failed read once as a warning: no variable', () async {
      await expectLater(
        savedRates(dataSource(localAppDataPath: null), 'USD'),
        throwsA(readFailed),
      );

      expectWarning(readMessage, stateError());
    });

    test('logs a failed save once as a warning: folder is a file', () async {
      fileSystem.file('$localAppData\\bitcoin_ticker')
        ..createSync(recursive: true)
        ..writeAsStringSync('not a folder');

      await expectLater(
        dataSource().saveSelectedCurrency('GBP'),
        throwsA(saveFailed),
      );

      expectWarning(saveMessage, isA<io.FileSystemException>());
    });

    test('logs a failed save once as a warning: old file unreadable', () async {
      failReads();
      writeStore('{}');

      await expectLater(
        dataSource().saveSelectedCurrency('GBP'),
        throwsA(saveFailed),
      );

      expectWarning(saveMessage, isA<io.FileSystemException>());
    });

    test('logs a failed save once as a warning: no variable', () async {
      await expectLater(
        dataSource(localAppDataPath: null).saveSelectedCurrency('GBP'),
        throwsA(saveFailed),
      );

      expectWarning(saveMessage, stateError());
    });

    for (final content in ['{"selected_currency": "GB', '[]']) {
      test(
        'logs damaged content once when a save replaces it: $content',
        () async {
          writeStore(content);

          await dataSource().saveSelectedCurrency('GBP');

          expectWarning(readMessage, isA<FormatException>());
        },
      );
    }

    test('logs nothing without a file, for a value of the wrong type, or after '
        'a good read and save', () async {
      await dataSource().getSelectedCurrency();
      await savedRates(dataSource(), 'USD');
      writeStore('{"selected_currency": 42, "rates": {"USD": 7}}');
      await dataSource().getSelectedCurrency();
      await savedRates(dataSource(), 'USD');
      await dataSource().saveSelectedCurrency('XYZ');
      await dataSource().getSelectedCurrency();
      await dataSource().saveRates(usd, currency: 'USD');
      await savedRates(dataSource(), 'USD');

      expect(logger.events, isEmpty);
    });
  });

  group('on the real file system', () {
    late io.Directory temp;

    setUp(() async {
      temp = await io.Directory.systemTemp.createTemp('bitcoin_ticker_test_');
    });

    tearDown(() => temp.delete(recursive: true));

    // `test`, not `testWidgets`: real IO does not complete inside the fake
    // async zone of `testWidgets`.
    test('saves and reads back on the real file system', () async {
      final local = CoinRateLocalDataSourceImpl(
        fileSystem: const LocalFileSystem(),
        localAppDataPath: temp.path,
        logger: logger,
      );

      expect(await local.getSelectedCurrency(), isNull);
      await local.saveSelectedCurrency('SEK');

      expect(await local.getSelectedCurrency(), 'SEK');
    });

    test('keeps both of two saves that overlap on the real disk', () async {
      final local = CoinRateLocalDataSourceImpl(
        fileSystem: const LocalFileSystem(),
        localAppDataPath: temp.path,
        logger: logger,
      );

      await Future.wait([
        local.saveSelectedCurrency('SEK'),
        local.saveRates(usd, currency: 'USD'),
      ]);

      expect(await local.getSelectedCurrency(), 'SEK');
      expect(await savedRates(local, 'USD'), usd);
    });
  });
}
