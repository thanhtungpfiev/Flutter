import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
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
import '../helpers/reveal_currency.dart';

/// F7 from the user's side: real DI graph from `init()`, only `http.Client`,
/// `FileSystem` and `Clock` are replaced. One [MemoryFileSystem] lives for
/// the whole test, so "closing and reopening the app" is `sl.reset()`,
/// `init()`, the same replacements again, and a new `createApp()`. A request
/// can be held open with a [Completer] to look at the screen mid-load.
void main() {
  late MemoryFileSystem disk;
  // What the machine's clock says.
  late DateTime now;
  // Answers per `vs_currencies` when the request is not held.
  late http.Response Function(String currency) respond;
  // While true, requests wait in [held] instead of being answered.
  late bool hold;
  late List<Completer<http.Response>> held;
  // Every currency the app asked for, in order.
  late List<String> sent;

  String body(String currency, num btc, num eth, num ltc) =>
      '{"bitcoin":{"$currency":$btc},"ethereum":{"$currency":$eth},'
      '"litecoin":{"$currency":$ltc}}';

  http.Response ok(String currency) => switch (currency) {
    'usd' => http.Response(fixture('coin_rates_usd.json'), 200),
    'sgd' => http.Response(body('sgd', 43210.75, 1350.5, 36.25), 200),
    'sek' => http.Response(body('sek', 37123.4, 1170.8, 31.15), 200),
    _ => http.Response('{}', 200),
  };

  // Newer USD prices, different in every coin from the fixture.
  http.Response newer(String currency) => switch (currency) {
    'usd' => http.Response(body('usd', 50111.25, 1600.75, 41.5), 200),
    _ => ok(currency),
  };

  http.Response offline(String _) => throw http.ClientException('offline');

  final localAppData = Platform.environment['LOCALAPPDATA'] ?? r'C:\nowhere';
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => now,
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        sent.add(currency);
        if (hold) {
          final reply = Completer<http.Response>();
          held.add(reply);
          return reply.future;
        }
        return respond(currency);
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    now = DateTime(2026, 12, 24, 14, 5);
    respond = ok;
    hold = false;
    held = [];
    sent = [];
    await bootApp();
  });

  tearDown(() => sl.reset());

  const offlineMessage = 'No internet connection';
  final picker = find.byType(DropdownButton<String>);
  final refresh = find.byTooltip('Refresh');
  final retry = find.widgetWithText(TextButton, 'Retry');
  final progressBar = find.byType(LinearProgressIndicator);
  final anyLabel = find.textContaining('Prices from');

  // The window of a test is wide, so the label is on one line. [when] is a
  // load on a full minute; the zone is the machine's.
  Finder label(String when) => find.descendant(
    of: find.byType(BottomBar),
    matching: find.textContaining(
      RegExp('^Prices from $when:00 GMT[+-]\\d{1,2}(:\\d{2})?\$'),
    ),
  );

  void expectCards(String btc, String eth, String ltc, String currency) {
    expect(priceCard('BTC', btc, currency), findsOneWidget);
    expect(priceCard('ETH', eth, currency), findsOneWidget);
    expect(priceCard('LTC', ltc, currency), findsOneWidget);
  }

  void expectUsd() => expectCards('46,942.50', '1,466.00', '39.36', 'USD');
  void expectNewerUsd() => expectCards('50,111.25', '1,600.75', '41.50', 'USD');
  void expectSgd() => expectCards('43,210.75', '1,350.50', '36.25', 'SGD');
  void expectNoPrices(String currency) => expectCards('?', '?', '?', currency);

  /// Lets frames run while a request is held; the progress bar animates for
  /// ever, so `pumpAndSettle` cannot be used then.
  Future<void> settle(WidgetTester tester) async {
    if (!hold) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

  /// Closes the app and starts it again on the same disk.
  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await sl.reset();
    sent = [];
    held = [];
    await bootApp();
    await openApp(tester);
  }

  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await settle(tester);
    // The list may open with the item just outside its visible part.
    await revealCurrency(tester, currency);
    await settle(tester);
    await tester.tap(find.text(currency).last);
    await settle(tester);
  }

  Future<void> tapRefresh(WidgetTester tester) async {
    await tester.tap(refresh);
    await settle(tester);
  }

  Future<void> tapRetry(WidgetTester tester) async {
    await tester.tap(find.text('Retry'));
    await settle(tester);
  }

  /// Answers the held request with what [answer] says for [currency].
  Future<void> release(
    WidgetTester tester,
    String currency, [
    http.Response Function(String)? answer,
  ]) async {
    final reply = held.removeAt(0);
    hold = false;
    try {
      reply.complete((answer ?? respond)(currency));
    } on http.ClientException catch (e) {
      reply.completeError(e);
    }
    await tester.pumpAndSettle();
  }

  group('F7 cached prices are saved per currency with their load time', () {
    testWidgets('gives each currency back its own prices and load time after '
        'reopening offline', (tester) async {
      await openApp(tester);
      now = DateTime(2026, 12, 25, 9, 30);
      await pick(tester, 'SGD');

      respond = offline;
      now = DateTime(2026, 12, 31, 23);
      await reopenApp(tester);

      expectSgd();
      expect(label('25 Dec, 09:30'), findsOneWidget);

      await pick(tester, 'USD');

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
    });

    testWidgets('keeps the newest load of a currency, with its time', (
      tester,
    ) async {
      await openApp(tester);
      respond = newer;
      now = DateTime(2026, 12, 24, 18, 45);
      await tapRefresh(tester);

      respond = offline;
      await reopenApp(tester);

      expectNewerUsd();
      expect(label('24 Dec, 18:45'), findsOneWidget);
    });

    const failures = <String, (int, String)>{
      'the rate limit': (429, 'Too Many Requests'),
      'a server error': (500, 'boom'),
      'an unusable answer': (200, '{"bitcoin":{"usd":1}}'),
    };
    for (final MapEntry(key: name, value: (status, text)) in failures.entries) {
      testWidgets('does not overwrite the saved prices or time when a load '
          'ends in $name', (tester) async {
        await openApp(tester);
        respond = (_) => http.Response(text, status);
        now = DateTime(2026, 12, 26, 8);
        await tapRefresh(tester);

        respond = offline;
        await reopenApp(tester);

        expectUsd();
        expect(label('24 Dec, 14:05'), findsOneWidget);
      });
    }
  });

  group('F7 cached prices on opening the app and changing currency', () {
    testWidgets('shows the saved prices and label while loading, then the new '
        'prices with their own time', (tester) async {
      await openApp(tester);
      hold = true;
      now = DateTime(2026, 12, 27, 7);

      await reopenApp(tester);

      expect(sent, ['usd']);
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      expect(progressBar, findsOneWidget);
      expect(tester.widget<DropdownButton<String>>(picker).onChanged, isNull);
      await tester.tap(refresh);
      await settle(tester);
      expect(sent, ['usd']);

      await release(tester, 'usd', newer);

      expectNewerUsd();
      expect(label('27 Dec, 07:00'), findsOneWidget);
      expect(progressBar, findsNothing);
    });

    testWidgets('shows the saved prices of the picked currency while loading, '
        'then the new prices with their own time', (tester) async {
      await openApp(tester);
      now = DateTime(2026, 12, 25, 9, 30);
      await pick(tester, 'SGD');
      hold = true;

      await pick(tester, 'USD');

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      expect(find.textContaining('SGD'), findsNothing);
      expect(progressBar, findsOneWidget);
      now = DateTime(2026, 12, 26, 8, 15);

      await release(tester, 'usd', newer);

      expectNewerUsd();
      expect(label('26 Dec, 08:15'), findsOneWidget);
    });

    testWidgets('labels the prices of a successful first load with its time', (
      tester,
    ) async {
      await openApp(tester);

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
    });
  });

  group('F7 cached prices label text and place', () {
    final cases = <(DateTime, String)>[
      (DateTime(2026, 12, 24, 14, 5), '24 Dec, 14:05'),
      (DateTime(2027, 1, 31, 0, 7), '31 Jan, 00:07'),
      (DateTime(2027, 5, 15, 12), '15 May, 12:00'),
      (DateTime(2027, 9, 10, 23, 59), '10 Sep, 23:59'),
      // A clock that answers in UTC still has to read as the machine's time.
      (DateTime(2026, 12, 24, 14, 5).toUtc(), '24 Dec, 14:05'),
    ];
    for (final (loadedAt, text) in cases) {
      testWidgets('reads "Prices from $text" for a load at $loadedAt', (
        tester,
      ) async {
        now = loadedAt;
        await openApp(tester);
        respond = offline;

        await reopenApp(tester);

        expect(label(text), findsOneWidget);
        expect(anyLabel, findsOneWidget);
      });
    }

    testWidgets('writes a one-digit day and hour in the same form', (
      tester,
    ) async {
      now = DateTime(2027, 1, 3, 9, 4);
      await openApp(tester);
      respond = offline;

      await reopenApp(tester);

      expect(
        find.textContaining(
          RegExp(r'^Prices from 0?3 Jan, 09:04:00 GMT[+-]\d{1,2}(:\d{2})?$'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sits on the app bar right beside the Refresh button', (
      tester,
    ) async {
      await openApp(tester);
      respond = offline;
      await reopenApp(tester);

      final text = tester.getRect(label('24 Dec, 14:05'));
      final button = tester.getRect(
        find.widgetWithIcon(IconButton, Icons.refresh),
      );

      expect(text.right, lessThanOrEqualTo(button.left));
      expect(button.left - text.right, lessThan(32));
      expect(text.center.dy, moreOrLessEquals(button.center.dy, epsilon: 8));
    });
  });

  group('F7 cached prices survive a failed load', () {
    final failures = <String, (http.Response Function(String), String)>{
      'the network is down': (offline, offlineMessage),
      'the rate limit is hit': (
        (_) => http.Response('Too Many Requests', 429),
        'Too many requests, try again in a minute',
      ),
      'the server fails': (
        (_) => http.Response('boom', 500),
        'Failed to load coin rates',
      ),
      'the answer is unusable': (
        (_) => http.Response('<html>', 200),
        'Unexpected response from CoinGecko',
      ),
    };
    for (final MapEntry(key: name, value: (answer, message))
        in failures.entries) {
      testWidgets('keeps the saved prices and label, with the error and Retry, '
          'when $name at start', (tester) async {
        await openApp(tester);
        respond = answer;
        now = DateTime(2026, 12, 28, 6);

        await reopenApp(tester);

        expectUsd();
        expect(label('24 Dec, 14:05'), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(retry, findsOneWidget);
        expect(progressBar, findsNothing);
        expect(
          tester.widget<DropdownButton<String>>(picker).onChanged,
          isNotNull,
        );
      });
    }

    testWidgets('keeps the saved prices and label when the request times out', (
      tester,
    ) async {
      await openApp(tester);
      hold = true;
      await reopenApp(tester);

      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();

      expect(find.text('Request timed out'), findsOneWidget);
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
    });

    testWidgets('keeps the saved prices and label of a picked currency whose '
        'load fails', (tester) async {
      await openApp(tester);
      now = DateTime(2026, 12, 25, 9, 30);
      await pick(tester, 'SGD');
      respond = offline;

      await pick(tester, 'USD');

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      expect(find.text(offlineMessage), findsOneWidget);
    });
  });

  group('F7 cached prices while reloading the same currency', () {
    testWidgets('keeps the label with their load time during Refresh of '
        'freshly loaded prices, and after it fails', (tester) async {
      await openApp(tester);
      now = DateTime(2026, 12, 24, 16, 20);
      hold = true;

      await tapRefresh(tester);

      expect(progressBar, findsOneWidget);
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);

      await release(tester, 'usd', offline);

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      expect(find.text(offlineMessage), findsOneWidget);
    });

    testWidgets('keeps the label during Retry until the new prices arrive', (
      tester,
    ) async {
      await openApp(tester);
      respond = offline;
      await tapRefresh(tester);
      hold = true;

      await tapRetry(tester);

      expect(progressBar, findsOneWidget);
      expect(find.text(offlineMessage), findsNothing);
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      now = DateTime(2026, 12, 24, 19);

      await release(tester, 'usd', newer);

      expectNewerUsd();
      expect(label('24 Dec, 19:00'), findsOneWidget);
    });

    testWidgets('keeps the label during Refresh of saved prices shown after a '
        'failed start, and after it fails again', (tester) async {
      await openApp(tester);
      respond = offline;
      now = DateTime(2026, 12, 29, 10);
      await reopenApp(tester);
      hold = true;

      await tapRefresh(tester);

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);

      await release(tester, 'usd', offline);

      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
    });

    testWidgets('labels the prices with the time of the latest successful '
        'reload, not of the first load', (tester) async {
      await openApp(tester);
      respond = newer;
      now = DateTime(2026, 12, 24, 15);
      await tapRefresh(tester);
      expect(label('24 Dec, 15:00'), findsOneWidget);
      respond = offline;
      now = DateTime(2026, 12, 24, 17);

      await tapRefresh(tester);

      expectNewerUsd();
      expect(label('24 Dec, 15:00'), findsOneWidget);
    });

    testWidgets('labels the prices of a picked currency after its own failed '
        'Refresh with its own load time', (tester) async {
      await openApp(tester);
      now = DateTime(2026, 12, 25, 9, 30);
      await pick(tester, 'SGD');
      respond = offline;

      await tapRefresh(tester);

      expectSgd();
      expect(label('25 Dec, 09:30'), findsOneWidget);
    });
  });

  group('F7 cached prices for a currency never loaded', () {
    testWidgets('shows ? and no label while loading and after failing on the '
        'very first start', (tester) async {
      hold = true;
      await openApp(tester);

      expectNoPrices('USD');
      expect(anyLabel, findsNothing);

      await release(tester, 'usd', offline);

      expectNoPrices('USD');
      expect(anyLabel, findsNothing);
      expect(find.text(offlineMessage), findsOneWidget);
    });

    testWidgets('never borrows the prices or label of another currency', (
      tester,
    ) async {
      await openApp(tester);
      respond = offline;
      now = DateTime(2026, 12, 24, 16);
      await tapRefresh(tester);
      expect(label('24 Dec, 14:05'), findsOneWidget);
      hold = true;

      await pick(tester, 'SGD');

      expectNoPrices('SGD');
      expect(anyLabel, findsNothing);
      expect(find.textContaining('46,942.50'), findsNothing);

      await release(tester, 'sgd', offline);

      expectNoPrices('SGD');
      expect(anyLabel, findsNothing);
      expect(find.textContaining('46,942.50'), findsNothing);
    });

    testWidgets('loads normally once the network is back', (tester) async {
      respond = offline;
      await openApp(tester);
      respond = ok;
      now = DateTime(2026, 12, 24, 14, 30);

      await tapRetry(tester);

      expectUsd();
      expect(label('24 Dec, 14:30'), findsOneWidget);
    });
  });

  group('F7 damaged saved data counts as none', () {
    /// The file the app itself wrote after one successful USD load.
    Future<String> savedByApp(WidgetTester tester) async {
      await openApp(tester);
      return disk.file(storeFile).readAsStringSync();
    }

    /// [saved] with every map value and list item run through [change],
    /// which tells the damage apart by the value it is given.
    Object? rewrite(Object? saved, Object? Function(Object? value) change) =>
        switch (saved) {
          final Map<String, dynamic> map => {
            for (final entry in map.entries)
              entry.key: rewrite(change(entry.value), change),
          },
          final List<dynamic> list => [
            for (final item in list) rewrite(change(item), change),
          ],
          _ => saved,
        };

    bool isTime(Object? value) =>
        value is String && DateTime.tryParse(value) != null;

    final damages = <String, String Function(String)>{
      'text that is not JSON': (_) => 'not json',
      'a truncated file': (saved) => saved.substring(0, saved.length ~/ 2),
      'an empty file': (_) => '',
      'a JSON array': (_) => '[1,2,3]',
      'prices turned into text': (saved) =>
          jsonEncode(rewrite(jsonDecode(saved), (v) => v is num ? 'lots' : v)),
      'prices turned into null': (saved) =>
          jsonEncode(rewrite(jsonDecode(saved), (v) => v is num ? null : v)),
      'a load time that cannot be read': (saved) => jsonEncode(
        rewrite(jsonDecode(saved), (v) => isTime(v) ? 'yesterday' : v),
      ),
      'a load time that is a number': (saved) =>
          jsonEncode(rewrite(jsonDecode(saved), (v) => isTime(v) ? 12 : v)),
      'one coin missing': (saved) => saved.replaceFirst('"ETH"', '"XXX"'),
    };

    for (final MapEntry(key: name, value: damage) in damages.entries) {
      testWidgets('shows ? without a label or a storage error for $name, then '
          'saves good data again', (tester) async {
        final saved = await savedByApp(tester);
        final damaged = damage(saved);
        expect(damaged, isNot(saved), reason: 'the damage changed nothing');
        disk.file(storeFile).writeAsStringSync(damaged);
        hold = true;

        await reopenApp(tester);

        expect(tester.takeException(), isNull);
        expectNoPrices('USD');
        expect(anyLabel, findsNothing);
        expect(find.byType(ErrorNotice), findsNothing);

        now = DateTime(2026, 12, 30, 11, 11);
        await release(tester, 'usd');
        expectUsd();

        respond = offline;
        await reopenApp(tester);
        expectUsd();
        expect(label('30 Dec, 11:11'), findsOneWidget);
      });
    }
  });

  group('F7 cached prices leave the selected currency (F6) alone', () {
    testWidgets('reopens on the picked currency after its prices were saved', (
      tester,
    ) async {
      await openApp(tester);
      await pick(tester, 'SGD');
      await tapRefresh(tester);
      hold = true;

      await reopenApp(tester);

      expect(sent, ['sgd']);
      expectSgd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      await release(tester, 'sgd');
    });

    testWidgets('keeps both the pick and the earlier saved prices when the '
        'picked currency never loads', (tester) async {
      await openApp(tester);
      respond = offline;
      await pick(tester, 'SGD');

      await reopenApp(tester);

      expect(sent, ['sgd']);
      expectNoPrices('SGD');

      await pick(tester, 'USD');
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
    });

    testWidgets('keeps every pick and price after several quick changes', (
      tester,
    ) async {
      await openApp(tester);
      now = DateTime(2026, 12, 25, 9, 30);
      await pick(tester, 'SGD');
      now = DateTime(2026, 12, 26, 10, 45);
      await pick(tester, 'SEK');
      respond = offline;

      await reopenApp(tester);

      expectCards('37,123.40', '1,170.80', '31.15', 'SEK');
      await pick(tester, 'SGD');
      expectSgd();
      expect(label('25 Dec, 09:30'), findsOneWidget);
      await pick(tester, 'USD');
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
    });

    testWidgets('still shows loaded prices, without any error, when nothing '
        'can be saved', (tester) async {
      // A file where the app's folder should be: nothing can be written.
      disk.file(appFolder).createSync(recursive: true);

      await openApp(tester);
      now = DateTime(2026, 12, 24, 14, 10);
      await tapRefresh(tester);

      expectUsd();
      expect(label('24 Dec, 14:10'), findsOneWidget);
      expect(find.byType(ErrorNotice), findsNothing);
    });
  });
}
