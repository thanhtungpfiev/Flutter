import 'dart:io' as io;

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const localAppData = r'C:\Users\u\AppData\Local';
  const storePath = '$localAppData\\bitcoin_ticker\\local_store.json';
  const readFailed = CacheException(message: 'Could not read saved settings');
  const saveFailed = CacheException(message: 'Could not save settings');

  late MemoryFileSystem fileSystem;

  CoinRateLocalDataSourceImpl dataSource({
    String? localAppDataPath = localAppData,
  }) => CoinRateLocalDataSourceImpl(
    fileSystem: fileSystem,
    localAppDataPath: localAppDataPath,
  );

  void writeStore(String content) => fileSystem.file(storePath)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() => fileSystem = MemoryFileSystem(style: FileSystemStyle.windows));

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
      );

      expect(await local.getSelectedCurrency(), isNull);
      await local.saveSelectedCurrency('SEK');

      expect(await local.getSelectedCurrency(), 'SEK');
    });
  });
}
