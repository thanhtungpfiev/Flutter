import 'dart:io' show Platform;

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/price_card.dart';

/// F6 from the user's side: real DI graph from `init()`, only `http.Client`
/// and `FileSystem` are replaced. One [MemoryFileSystem] lives for the whole
/// test, so "closing and reopening the app" is `sl.reset()`, `init()`, the
/// same replacements again, and a new `createApp()`.
void main() {
  // Answers per `vs_currencies`.
  late http.Response Function(String currency) respond;
  // Every currency the app asked for, in order.
  late List<String> sent;
  // The machine's disk, kept across reopenings of the app.
  late MemoryFileSystem disk;

  String body(String currency, num btc, num eth, num ltc) =>
      '{"bitcoin":{"$currency":$btc},"ethereum":{"$currency":$eth},'
      '"litecoin":{"$currency":$ltc}}';

  http.Response ok(String currency) => switch (currency) {
    'usd' => http.Response(fixture('coin_rates_usd.json'), 200),
    'sgd' => http.Response(body('sgd', 43210.75, 1350.5, 36.25), 200),
    'gbp' => http.Response(body('gbp', 31234.5, 980.25, 27.75), 200),
    'sek' => http.Response(body('sek', 37123.4, 1170.8, 31.15), 200),
    _ => http.Response('{}', 200),
  };

  http.Response offline(String _) => throw http.ClientException('offline');

  // Where the app keeps its settings, as the user manual describes it.
  final localAppData = Platform.environment['LOCALAPPDATA'] ?? r'C:\nowhere';
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        sent.add(currency);
        return respond(currency);
      }),
    );
  }

  setUp(() async {
    respond = ok;
    sent = [];
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    await bootApp();
  });

  tearDown(() => sl.reset());

  final picker = find.byType(DropdownButton<String>);

  /// The currency the closed picker shows to the user.
  Finder pickerShows(String currency) =>
      find.descendant(of: picker, matching: find.text(currency));

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(await createApp());
    await tester.pumpAndSettle();
  }

  /// Closes the app and starts it again on the same disk.
  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await sl.reset();
    sent = [];
    await bootApp();
    await openApp(tester);
  }

  /// The list opens upwards from the picker, so only currencies listed
  /// above the current one are in reach without scrolling.
  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text(currency).last);
    await tester.pumpAndSettle();
  }

  /// Leaves [content] in the settings file, as a previous run (or a user
  /// editing it by hand) would.
  void saveOnDisk(String content) {
    disk.directory(appFolder).createSync(recursive: true);
    disk.file(storeFile).writeAsStringSync(content);
  }

  void expectUsdPrices() {
    expect(pickerShows('USD'), findsOneWidget);
    expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
    expect(priceCard('ETH', '1,466.00', 'USD'), findsOneWidget);
    expect(priceCard('LTC', '39.36', 'USD'), findsOneWidget);
  }

  group('F6 remember the selected currency', () {
    testWidgets('opens on USD the very first time', (tester) async {
      await openApp(tester);

      expectUsdPrices();
      expect(sent, ['usd']);
    });

    testWidgets('reopens on the currency the user picked last time, with its '
        'prices', (tester) async {
      await openApp(tester);
      await pick(tester, 'SGD');
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);

      await reopenApp(tester);

      expect(pickerShows('SGD'), findsOneWidget);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
      expect(priceCard('ETH', '1,350.50', 'SGD'), findsOneWidget);
      expect(priceCard('LTC', '36.25', 'SGD'), findsOneWidget);
      expect(find.textContaining('USD'), findsNothing);
      expect(sent, ['sgd']);
    });

    testWidgets('shows the saved currency from the first frame and never '
        'USD', (tester) async {
      saveOnDisk('{"selected_currency":"GBP"}');

      await tester.pumpWidget(await createApp());

      expect(pickerShows('GBP'), findsOneWidget);
      expect(find.textContaining('USD'), findsNothing);

      await tester.pumpAndSettle();
      expect(priceCard('BTC', '31,234.50', 'GBP'), findsOneWidget);
      expect(find.textContaining('USD'), findsNothing);
      expect(sent, ['gbp']);
    });

    testWidgets('keeps the remembered currency across several reopenings '
        'without a new pick', (tester) async {
      await openApp(tester);
      await pick(tester, 'SGD');

      await reopenApp(tester);
      await reopenApp(tester);

      expect(pickerShows('SGD'), findsOneWidget);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
    });

    testWidgets('remembers the latest of several picks', (tester) async {
      await openApp(tester);
      await pick(tester, 'SGD');
      await pick(tester, 'SEK');

      await reopenApp(tester);

      expect(pickerShows('SEK'), findsOneWidget);
      expect(priceCard('BTC', '37,123.40', 'SEK'), findsOneWidget);
      expect(sent, ['sek']);
    });

    testWidgets('remembers a currency picked while offline, even though its '
        'prices never loaded', (tester) async {
      await openApp(tester);
      respond = offline;
      await pick(tester, 'SGD');
      expect(find.text('No internet connection'), findsOneWidget);

      respond = ok;
      await reopenApp(tester);

      expect(pickerShows('SGD'), findsOneWidget);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
    });
  });

  group('F6 unusable saved currency falls back to USD', () {
    const cases = {
      'a code not in the currency list': '{"selected_currency":"XYZ"}',
      'a lowercase code': '{"selected_currency":"gbp"}',
      'an empty code': '{"selected_currency":""}',
      'a number instead of a code': '{"selected_currency":42}',
      'a JSON object without the currency': '{"something_else":"GBP"}',
      'a JSON array': '["GBP"]',
      'JSON null': 'null',
      'text that is not JSON': 'GBP',
      'a truncated file': '{"selected_currency":"GB',
      'an empty file': '',
    };

    for (final MapEntry(key: description, value: content) in cases.entries) {
      testWidgets('opens on USD with its prices and no error when the saved '
          'file holds $description', (tester) async {
        saveOnDisk(content);

        await openApp(tester);

        expectUsdPrices();
        expect(find.byType(ErrorNotice), findsNothing);
        expect(sent, ['usd']);
      });
    }

    testWidgets('opens on USD when the settings folder cannot be read', (
      tester,
    ) async {
      // A file where the app's folder should be.
      disk.file(appFolder).createSync(recursive: true);

      await openApp(tester);

      expectUsdPrices();
      expect(find.byType(ErrorNotice), findsNothing);
    });

    testWidgets('a new pick repairs a damaged file, so the next start uses '
        'it', (tester) async {
      saveOnDisk('not json at all');
      await openApp(tester);
      await pick(tester, 'SGD');

      await reopenApp(tester);

      expect(pickerShows('SGD'), findsOneWidget);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
    });
  });

  group('F6 failed save does not block prices', () {
    testWidgets('shows the prices of the picked currency without any error '
        'when the choice cannot be saved', (tester) async {
      // A file where the app's folder should be: nothing can be written.
      disk.file(appFolder).createSync(recursive: true);
      await openApp(tester);

      await pick(tester, 'SGD');

      expect(pickerShows('SGD'), findsOneWidget);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
      expect(priceCard('ETH', '1,350.50', 'SGD'), findsOneWidget);
      expect(priceCard('LTC', '36.25', 'SGD'), findsOneWidget);
      expect(find.byType(ErrorNotice), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('Refresh and further picks still work after a failed save', (
      tester,
    ) async {
      disk.file(appFolder).createSync(recursive: true);
      await openApp(tester);
      await pick(tester, 'SGD');

      await tester.tap(find.byTooltip('Refresh'));
      await tester.pumpAndSettle();
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);

      await pick(tester, 'SEK');
      expect(priceCard('BTC', '37,123.40', 'SEK'), findsOneWidget);
      expect(find.byType(ErrorNotice), findsNothing);
      expect(sent, ['usd', 'sgd', 'sgd', 'sek']);
    });

    testWidgets('reopens on USD after a pick that could not be saved', (
      tester,
    ) async {
      disk.file(appFolder).createSync(recursive: true);
      await openApp(tester);
      await pick(tester, 'SGD');

      await reopenApp(tester);

      expectUsdPrices();
      expect(find.byType(ErrorNotice), findsNothing);
    });
  });
}
