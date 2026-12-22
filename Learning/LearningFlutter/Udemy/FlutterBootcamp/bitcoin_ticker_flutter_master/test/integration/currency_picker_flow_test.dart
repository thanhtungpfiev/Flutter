import 'dart:async';

import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';

/// F9 (and the F2 criterion it keeps) from the user's side: real DI graph
/// from `init()`, only `http.Client` is replaced. A request can be held
/// open with a [Completer] to keep the app in "loading" for as long as the
/// test needs, without waiting on real time.
void main() {
  // Answers per `vs_currencies` when the request is not held.
  late http.Response Function(String currency) respond;
  // Requests waiting to be answered, in the order the app sent them.
  late List<({String currency, Completer<http.Response> reply})> held;
  // Currencies whose next request is held instead of answered at once.
  late Set<String> holdNext;

  String body(String currency, num btc, num eth, num ltc) =>
      '{"bitcoin":{"$currency":$btc},"ethereum":{"$currency":$eth},'
      '"litecoin":{"$currency":$ltc}}';

  http.Response ok(String currency) => switch (currency) {
    'usd' => http.Response(fixture('coin_rates_usd.json'), 200),
    'sgd' => http.Response(body('sgd', 43210.75, 1350.5, 36.25), 200),
    'sek' => http.Response(body('sek', 37123.4, 1170.8, 31.15), 200),
    _ => http.Response('{}', 200),
  };

  setUp(() async {
    respond = ok;
    held = [];
    holdNext = {};
    await init();
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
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

  final picker = find.byType(DropdownButton<String>);
  final progressBar = find.byType(LinearProgressIndicator);

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  }

  bool pickerEnabled(WidgetTester tester) =>
      tester.widget<DropdownButton<String>>(picker).onChanged != null;

  /// The currency the closed picker shows to the user.
  Finder pickerShows(String currency) =>
      find.descendant(of: picker, matching: find.text(currency));

  /// Counts on-screen labels of [currency]; an open list adds one more.
  int labelsOf(String currency) => find.text(currency).evaluate().length;

  /// Picks [currency] from the list without waiting for the load to end
  /// (the progress bar animates forever, so `pumpAndSettle` cannot be used
  /// while a request is held).
  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(currency).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Answers held request [index] and lets the screen catch up.
  Future<void> answer(WidgetTester tester, int index) async {
    final request = held[index];
    request.reply.complete(respond(request.currency));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Answers every request still held so no load outlives the test.
  Future<void> finish(WidgetTester tester) async {
    for (final request in held) {
      if (!request.reply.isCompleted) {
        request.reply.complete(respond(request.currency));
      }
    }
    await tester.pumpAndSettle();
  }

  group('F9 currency picker locked while loading', () {
    testWidgets('greys out the picker and keeps showing the currency being '
        'loaded after the user picks another currency', (tester) async {
      await openApp(tester);
      holdNext.add('sgd');

      await pick(tester, 'SGD');

      expect(progressBar, findsOneWidget);
      expect(pickerEnabled(tester), isFalse);
      expect(pickerShows('SGD'), findsOneWidget);
      expect(pickerShows('USD'), findsNothing);

      await finish(tester);
    });

    testWidgets('does not open the currency list when the user taps the '
        'picker while loading', (tester) async {
      await openApp(tester);
      holdNext.add('sgd');
      await pick(tester, 'SGD');
      final before = labelsOf('SGD');

      await tester.tap(picker, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(labelsOf('SGD'), before);
      expect(find.text('SEK'), findsNothing);

      await finish(tester);
    });

    testWidgets('locks the picker during the first load when the app opens', (
      tester,
    ) async {
      holdNext.add('usd');

      await tester.pumpWidget(const MyApp());
      await tester.pump();

      expect(progressBar, findsOneWidget);
      expect(pickerEnabled(tester), isFalse);
      expect(pickerShows('USD'), findsOneWidget);

      await finish(tester);
    });

    testWidgets('locks the picker while Refresh is loading', (tester) async {
      await openApp(tester);
      holdNext.add('usd');

      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump();

      expect(progressBar, findsOneWidget);
      expect(pickerEnabled(tester), isFalse);
      expect(pickerShows('USD'), findsOneWidget);

      await finish(tester);
    });

    testWidgets('locks the picker while Retry is loading', (tester) async {
      respond = (_) => http.Response('Too Many Requests', 429);
      await openApp(tester);
      respond = ok;
      holdNext.add('usd');

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(progressBar, findsOneWidget);
      expect(pickerEnabled(tester), isFalse);

      await finish(tester);
    });

    testWidgets('unlocks the picker once the prices load, and the user can '
        'pick another currency', (tester) async {
      await openApp(tester);
      holdNext.add('sgd');
      await pick(tester, 'SGD');

      await answer(tester, 0);
      await tester.pumpAndSettle();

      expect(progressBar, findsNothing);
      expect(find.text('1 BTC = 43,210.75 SGD'), findsOneWidget);
      expect(pickerEnabled(tester), isTrue);
      expect(pickerShows('SGD'), findsOneWidget);

      final before = labelsOf('SGD');
      await tester.tap(picker);
      await tester.pumpAndSettle();
      expect(labelsOf('SGD'), greaterThan(before));

      // The picker sits low on the screen, so the list opens upwards: pick
      // a currency listed above the current one.
      await tester.tap(find.text('SEK').last);
      await tester.pumpAndSettle();

      expect(find.text('1 BTC = 37,123.40 SEK'), findsOneWidget);
      expect(find.textContaining('SGD'), findsNothing);
    });

    testWidgets('unlocks the picker after a failed load, still showing the '
        'failed currency, and picking again starts a new load', (tester) async {
      await openApp(tester);
      respond = (_) => throw http.ClientException('offline');

      await pick(tester, 'SGD');
      await tester.pumpAndSettle();

      expect(find.text('No internet connection'), findsOneWidget);
      expect(progressBar, findsNothing);
      expect(pickerEnabled(tester), isTrue);
      expect(pickerShows('SGD'), findsOneWidget);

      respond = ok;
      holdNext.add('sek');
      await pick(tester, 'SEK');

      expect(progressBar, findsOneWidget);
      expect(pickerShows('SEK'), findsOneWidget);
      expect(pickerEnabled(tester), isFalse);

      await finish(tester);
    });
  });

  group('F2 late result of the old currency (kept by F9)', () {
    // The picker is locked while loading, so the only way left to have two
    // requests in flight is Retry on an error SnackBar that is still shown
    // after the user picked another currency. Whichever answer comes back
    // first, the screen ends on the request started last, and the picker
    // agrees with the cards.
    for (final olderAnswersLast in [true, false]) {
      testWidgets('shows the most recently requested currency when the '
          '${olderAnswersLast ? 'older' : 'newer'} request answers last', (
        tester,
      ) async {
        respond = (_) => throw http.ClientException('offline');
        await openApp(tester);
        expect(find.text('Retry'), findsOneWidget);

        respond = ok;
        holdNext.addAll({'usd', 'sek'});
        await pick(tester, 'SEK');
        expect(find.text('Retry'), findsOneWidget);
        await tester.tap(find.text('Retry'));
        await tester.pump();
        expect(held, hasLength(2), reason: 'Retry should start a 2nd load');

        final latest = held.last.currency.toUpperCase();
        final older = held.first.currency.toUpperCase();
        expect(latest, isNot(older));
        for (final i in olderAnswersLast ? [1, 0] : [0, 1]) {
          await answer(tester, i);
        }
        await tester.pumpAndSettle();

        expect(progressBar, findsNothing);
        expect(pickerEnabled(tester), isTrue);
        expect(pickerShows(latest), findsOneWidget);
        expect(find.textContaining(' $latest'), findsNWidgets(3));
        expect(find.textContaining(' $older'), findsNothing);
      });
    }
  });
}
