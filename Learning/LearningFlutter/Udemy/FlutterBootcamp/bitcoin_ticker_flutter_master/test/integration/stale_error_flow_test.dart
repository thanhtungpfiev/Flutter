import 'dart:async';

import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/currency_panel.dart';
import '../helpers/price_card.dart';

/// F10 from the user's side: real DI graph from `init()`, only `http.Client`
/// and `FileSystem` are replaced. A request can be held open with a
/// [Completer] so the test looks at the screen while a load is running,
/// without waiting on real time; every request the app sends is counted.
void main() {
  // Answers per `vs_currencies` when the request is not held.
  late http.Response Function(String currency) respond;
  // Requests waiting to be answered, in the order the app sent them.
  late List<({String currency, Completer<http.Response> reply})> held;
  // Currencies whose next request is held instead of answered at once.
  late Set<String> holdNext;
  // Every currency the app asked for, in order.
  late List<String> sent;

  String body(String currency, num btc, num eth, num ltc) =>
      '{"bitcoin":{"$currency":$btc},"ethereum":{"$currency":$eth},'
      '"litecoin":{"$currency":$ltc}}';

  http.Response ok(String currency) => switch (currency) {
    'usd' => http.Response(fixture('coin_rates_usd.json'), 200),
    'sgd' => http.Response(body('sgd', 43210.75, 1350.5, 36.25), 200),
    _ => http.Response('{}', 200),
  };

  http.Response offline(String _) => throw http.ClientException('offline');

  setUp(() async {
    respond = ok;
    held = [];
    holdNext = {};
    sent = [];
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(
      () => MemoryFileSystem(style: FileSystemStyle.windows),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        sent.add(currency);
        if (holdNext.remove(currency)) {
          final reply = Completer<http.Response>();
          held.add((currency: currency, reply: reply));
          return reply.future;
        }
        return respond(currency);
      }),
    );
  });

  tearDown(() => sl.reset());

  const offlineMessage = 'No internet connection';
  const rateLimitMessage = 'Too many requests, try again in a minute';
  final picker = currencyButton;
  final progressBar = find.byType(LinearProgressIndicator);
  final retry = find.widgetWithText(TextButton, 'Retry');
  final refresh = find.byTooltip('Refresh');

  /// Opens the app with the network down, so the first load fails and the
  /// error bar is on screen.
  Future<void> openAppOffline(WidgetTester tester) async {
    respond = offline;
    await tester.pumpWidget(await createApp());
    await tester.pumpAndSettle();
    expect(find.text(offlineMessage), findsOneWidget);
    expect(retry, findsOneWidget);
  }

  /// Lets the frame after a tap run, plus time for any bar animation; the
  /// progress bar animates forever, so `pumpAndSettle` cannot be used while
  /// a request is held.
  Future<void> settleWhileLoading(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await settleWhileLoading(tester);
    await tester.tap(currencyTile(currency));
    await settleWhileLoading(tester);
  }

  Finder pickerShows(String currency) =>
      find.descendant(of: picker, matching: find.text(currency));

  /// Answers every request still held so no load outlives the test.
  Future<void> finish(WidgetTester tester) async {
    for (final request in held) {
      if (!request.reply.isCompleted) {
        request.reply.complete(respond(request.currency));
      }
    }
    await tester.pumpAndSettle();
  }

  group('F10 stale error hidden when a new load starts', () {
    testWidgets('hides the error bar as soon as the user taps Refresh', (
      tester,
    ) async {
      await openAppOffline(tester);
      respond = ok;
      holdNext.add('usd');

      await tester.tap(refresh);
      await settleWhileLoading(tester);

      expect(progressBar, findsOneWidget);
      expect(find.text(offlineMessage), findsNothing);
      expect(retry, findsNothing);

      await finish(tester);
      expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
    });

    testWidgets('hides the error bar as soon as the user taps Retry', (
      tester,
    ) async {
      await openAppOffline(tester);
      respond = ok;
      holdNext.add('usd');

      await tester.tap(find.text('Retry'));
      await settleWhileLoading(tester);

      expect(progressBar, findsOneWidget);
      expect(find.text(offlineMessage), findsNothing);
      expect(retry, findsNothing);

      await finish(tester);
    });

    testWidgets('hides the error bar as soon as the user picks another '
        'currency, sends one request and ends on that currency', (
      tester,
    ) async {
      await openAppOffline(tester);
      respond = ok;
      holdNext.add('sgd');
      final before = sent.length;

      await pick(tester, 'SGD');

      expect(progressBar, findsOneWidget);
      expect(find.text(offlineMessage), findsNothing);
      expect(retry, findsNothing);
      expect(sent.sublist(before), ['sgd']);

      await finish(tester);

      expect(sent.sublist(before), ['sgd']);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
      expect(find.textContaining('USD'), findsNothing);
      expect(pickerShows('SGD'), findsOneWidget);
      expect(find.text(offlineMessage), findsNothing);
    });

    testWidgets('shows only the new error when the reload fails again', (
      tester,
    ) async {
      await openAppOffline(tester);
      respond = (_) => http.Response('Too Many Requests', 429);

      await tester.tap(refresh);
      await tester.pumpAndSettle();

      expect(find.text(rateLimitMessage), findsOneWidget);
      expect(find.text(offlineMessage), findsNothing);
      expect(retry, findsOneWidget);
    });
  });

  group('F10 one load at a time', () {
    testWidgets('sends one request when the user taps Refresh twice before '
        'the screen updates', (tester) async {
      await tester.pumpWidget(await createApp());
      await tester.pumpAndSettle();
      holdNext.add('usd');
      final before = sent.length;

      await tester.tap(refresh);
      await tester.tap(refresh);
      await settleWhileLoading(tester);

      expect(sent.length - before, 1);

      await finish(tester);
      expect(sent.length - before, 1);
    });

    testWidgets('sends one request when the user taps Retry and Refresh '
        'before the screen updates', (tester) async {
      await openAppOffline(tester);
      respond = ok;
      holdNext.add('usd');
      final before = sent.length;

      await tester.tap(find.text('Retry'));
      await tester.tap(refresh);
      await settleWhileLoading(tester);

      expect(sent.length - before, 1);
      expect(find.text(offlineMessage), findsNothing);

      await finish(tester);
      expect(sent.length - before, 1);
      expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
    });

    testWidgets('sends no new request when the user taps Refresh or the '
        'picker while a load is running', (tester) async {
      await openAppOffline(tester);
      respond = ok;
      holdNext.add('sgd');
      await pick(tester, 'SGD');
      final before = sent.length;

      await tester.tap(refresh, warnIfMissed: false);
      await tester.tap(picker, warnIfMissed: false);
      await settleWhileLoading(tester);

      expect(sent.length, before);

      await finish(tester);
      expect(sent.length, before);
      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
    });
  });

  group('F10 error bar stays until a new load', () {
    testWidgets('keeps the error bar with Retry when the user does nothing', (
      tester,
    ) async {
      await openAppOffline(tester);
      final before = sent.length;

      // Short of 60 seconds: the auto refresh (F8) starts a load then, and
      // that hides the bar.
      for (var i = 0; i < 55; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(find.text(offlineMessage), findsOneWidget);
      expect(retry, findsOneWidget);
      expect(sent.length, before);
    });
  });
}
