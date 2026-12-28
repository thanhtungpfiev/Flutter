import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/storage/local_store.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/datasources/coin_rate_local_data_source.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rate_model.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_app_logger.dart';

void main() {
  const localAppData = r'C:\Users\u\AppData\Local';
  const storePath = '$localAppData\\bitcoin_ticker\\local_store.json';
  const readFailed = CacheException(message: 'Could not read saved settings');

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
    LocalStore(
      fileSystem: fileSystem,
      localAppDataPath: localAppDataPath,
      logger: logger,
    ),
  );

  void writeStore(String content) => fileSystem.file(storePath)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() {
    fileSystem = MemoryFileSystem(style: FileSystemStyle.windows);
    logger = FakeAppLogger();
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
    // A value of the wrong kind counts as not saved: it is no failure.
    expect(
      logger.events.where((event) => event.level != LogLevel.debug),
      isEmpty,
    );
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

  test(
    'replaces rates that is not an object and keeps the other keys',
    () async {
      writeStore('{"selected_currency": "GBP", "rates": 7}');

      await dataSource().saveRates(usd, currency: 'USD');

      expect(await savedRates(dataSource(), 'USD'), usd);
      expect(
        fileSystem.file(storePath).readAsStringSync(),
        contains('"selected_currency":"GBP"'),
      );
    },
  );

  group('takes turns', () {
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
  });
}
