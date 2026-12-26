import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/price_card.dart';

/// F8 from the user's side: real DI graph from `init()`, only `http.Client`,
/// `FileSystem` and `Clock` are replaced. The 60 seconds are the fake time of
/// `testWidgets`; every request is stamped with it, so the tests can say when
/// the app asked, not only how often.
void main() {
  late MemoryFileSystem disk;
  // What the machine's clock says on the `Prices from` label.
  late DateTime wall;
  late _FakeApi api;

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

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => wall,
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(() => api);
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    wall = DateTime(2026, 12, 24, 14, 5);
    api = _FakeApi(ok);
    await bootApp();
  });

  tearDown(() => sl.reset());

  const second = Duration(seconds: 1);
  const tick = Duration(milliseconds: 100);
  const cycle = Duration(seconds: 60);
  const offlineMessage = 'No internet connection';
  final picker = find.byType(DropdownButton<String>);
  final refresh = find.byTooltip('Refresh');
  final errorNotice = find.byType(ErrorNotice);
  final retry = find.widgetWithText(TextButton, 'Retry');
  final progressBar = find.byType(LinearProgressIndicator);
  final anyLabel = find.textContaining('Prices from');

  // The window of a test is wide, so the label is on one line. [when] is a
  // load on a full minute; the zone is the machine's.
  Finder label(String when) => find.textContaining(
    RegExp('^Prices from $when:00 GMT[+-]\\d{1,2}(:\\d{2})?\$'),
  );

  void expectCards(String btc, String eth, String ltc, String currency) {
    expect(priceCard('BTC', btc, currency), findsOneWidget);
    expect(priceCard('ETH', eth, currency), findsOneWidget);
    expect(priceCard('LTC', ltc, currency), findsOneWidget);
  }

  void expectUsd() => expectCards('46,942.50', '1,466.00', '39.36', 'USD');
  void expectNewerUsd() => expectCards('50,111.25', '1,600.75', '41.50', 'USD');
  void expectSgd() => expectCards('43,210.75', '1,350.50', '36.25', 'SGD');

  bool pickerEnabled(WidgetTester tester) =>
      tester.widget<DropdownButton<String>>(picker).onChanged != null;

  bool refreshEnabled(WidgetTester tester) =>
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.refresh))
          .onPressed !=
      null;

  DateTime now(WidgetTester tester) => tester.binding.clock.now();

  /// Lets [time] pass, then draws whatever it changed.
  Future<void> wait(WidgetTester tester, Duration time) async {
    await tester.pump(time);
    await tester.pump();
  }

  /// Lets frames run; the progress bar animates for ever while a request is
  /// pending, so `pumpAndSettle` cannot be used then.
  Future<void> settle(WidgetTester tester) async {
    if (api.pending == 0) {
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

  /// No request before [due], exactly one at [due].
  Future<void> expectNextRequestAt(WidgetTester tester, DateTime due) async {
    final before = api.calls.length;
    await wait(tester, due.difference(now(tester)) - tick);
    expect(api.calls.length, before, reason: 'a request came too soon');
    await wait(tester, tick);
    expect(api.calls.length, before + 1, reason: 'no request when due');
    expect(api.calls.last.at, due);
    await settle(tester);
  }

  /// Waits for the request due 60 seconds after the latest one.
  Future<void> autoRefresh(WidgetTester tester) =>
      expectNextRequestAt(tester, api.calls.last.at.add(cycle));

  /// The closed picker shows one item; the open list adds many more.
  bool listOpen() =>
      find.byType(DropdownMenuItem<String>).evaluate().length > 1;

  Future<void> openList(WidgetTester tester) async {
    await tester.tap(picker);
    await settle(tester);
    expect(listOpen(), isTrue);
  }

  Future<void> choose(WidgetTester tester, String currency) async {
    // The list may open with the item just outside its visible part.
    await tester.ensureVisible(find.text(currency).last);
    await settle(tester);
    await tester.tap(find.text(currency).last);
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String currency) async {
    await openList(tester);
    await choose(tester, currency);
  }

  Future<void> closeList(WidgetTester tester) async {
    await tester.tapAt(const Offset(5, 300));
    await settle(tester);
    expect(listOpen(), isFalse);
  }

  Future<void> tapRefresh(WidgetTester tester) async {
    await tester.tap(refresh);
    await settle(tester);
  }

  Future<void> tapRetry(WidgetTester tester) async {
    await tester.tap(find.text('Retry'));
    await settle(tester);
  }

  group('F8 auto refresh every 60 seconds', () {
    testWidgets('loads new prices by itself after 60 seconds, not sooner', (
      tester,
    ) async {
      await openApp(tester);
      expectUsd();
      api.respond = newer;
      wall = DateTime(2026, 12, 24, 14, 6);

      await autoRefresh(tester);

      expectNewerUsd();
      expect(label('24 Dec, 14:06'), findsOneWidget);
      expect(errorNotice, findsNothing);
      expect(progressBar, findsNothing);
    });

    testWidgets('keeps refreshing, once a minute, for as long as it is open', (
      tester,
    ) async {
      await openApp(tester);

      for (var i = 0; i < 10; i++) {
        api.respond = i.isEven ? newer : ok;
        await autoRefresh(tester);
        i.isEven ? expectNewerUsd() : expectUsd();
      }

      expect(api.calls, hasLength(11));
    });

    testWidgets('asks for all three coins with one request per refresh', (
      tester,
    ) async {
      await openApp(tester);
      await autoRefresh(tester);
      await autoRefresh(tester);

      expect(api.calls, hasLength(3));
      for (final call in api.calls) {
        expect(call.url.scheme, 'https');
        expect(call.url.queryParameters['ids']?.split(','), [
          'bitcoin',
          'ethereum',
          'litecoin',
        ]);
        expect(call.url.queryParameters['vs_currencies'], 'usd');
      }
    });

    testWidgets('looks like any other load while it runs, with the old prices '
        'still on the cards', (tester) async {
      await openApp(tester);
      api.hold = true;
      wall = DateTime(2026, 12, 24, 14, 6);

      await autoRefresh(tester);

      expect(progressBar, findsOneWidget);
      expect(refreshEnabled(tester), isFalse);
      expect(pickerEnabled(tester), isFalse);
      expectUsd();
      expect(label('24 Dec, 14:05'), findsOneWidget);
      await tester.tap(refresh);
      await tester.tap(picker);
      await settle(tester);
      expect(listOpen(), isFalse);
      expect(api.calls, hasLength(2));

      api.release(newer);
      await tester.pumpAndSettle();

      expectNewerUsd();
      expect(label('24 Dec, 14:06'), findsOneWidget);
      expect(refreshEnabled(tester), isTrue);
      expect(pickerEnabled(tester), isTrue);
    });

    testWidgets('goes on while the window is minimised', (tester) async {
      await openApp(tester);
      api.respond = newer;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);

      await wait(tester, cycle);

      expect(api.calls, hasLength(2));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expectNewerUsd();
    });

    testWidgets('saves what it loads, with its time, for the next start', (
      tester,
    ) async {
      await openApp(tester);
      api.respond = newer;
      wall = DateTime(2026, 12, 24, 14, 6);
      await autoRefresh(tester);
      await tester.pumpWidget(const SizedBox());
      await sl.reset();
      api = _FakeApi(offline);
      await bootApp();

      await openApp(tester);

      expectNewerUsd();
      expect(label('24 Dec, 14:06'), findsOneWidget);
    });
  });

  group('F8 never two requests at the same time', () {
    for (final (name, stall) in [
      ('never answers', _Stall.headers),
      ('stops halfway through the answer', _Stall.body),
    ]) {
      testWidgets('keeps one request at a time, at least 60 seconds apart, '
          'while the server $name', (tester) async {
        await openApp(tester);
        api.stall = stall;
        wall = DateTime(2026, 12, 24, 14, 30);

        for (var i = 0; i < 600; i++) {
          await wait(tester, second);
          expect(errorNotice, findsNothing);
        }

        expect(api.maxPending, 1);
        for (var i = 1; i < api.calls.length; i++) {
          final gap = api.calls[i].at.difference(api.calls[i - 1].at);
          expect(gap, greaterThanOrEqualTo(cycle));
          // 30 s timeout plus at most one full cycle after it.
          expect(gap, lessThanOrEqualTo(cycle + second * 30));
        }
        expect(api.calls.length, greaterThanOrEqualTo(7));
        expectUsd();
        expect(label('24 Dec, 14:05'), findsOneWidget);

        api
          ..stall = null
          ..respond = newer;
        wall = DateTime(2026, 12, 24, 15);
        for (var i = 0; i < 100; i++) {
          await wait(tester, second);
        }
        await tester.pumpAndSettle();
        expectNewerUsd();
        expect(label('24 Dec, 15:00'), findsOneWidget);
        expect(api.maxPending, 1);
      });
    }
  });

  group('F8 the 60 seconds start again', () {
    testWidgets('after Refresh', (tester) async {
      await openApp(tester);
      await wait(tester, second * 40);
      final tapped = now(tester);
      await tapRefresh(tester);
      expect(api.calls, hasLength(2));

      await expectNextRequestAt(tester, tapped.add(cycle));
    });

    testWidgets('after Retry', (tester) async {
      api.respond = offline;
      await openApp(tester);
      await wait(tester, second * 40);
      api.respond = ok;
      final tapped = now(tester);
      await tapRetry(tester);
      expect(api.calls, hasLength(2));

      await expectNextRequestAt(tester, tapped.add(cycle));
    });

    testWidgets('after another currency is picked, which the auto refresh then '
        'loads', (tester) async {
      await openApp(tester);
      await wait(tester, second * 40);
      await pick(tester, 'SGD');
      expect(api.calls, hasLength(2));

      await autoRefresh(tester);

      expect(api.currencies, ['usd', 'sgd', 'sgd']);
      expectSgd();
    });

    testWidgets('when the currency list is opened and closed again', (
      tester,
    ) async {
      await openApp(tester);
      await wait(tester, second * 50);
      final opened = now(tester);
      await openList(tester);
      await closeList(tester);

      await expectNextRequestAt(tester, opened.add(cycle));
    });

    testWidgets('when the currency list is opened with the keyboard', (
      tester,
    ) async {
      await openApp(tester);
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = primaryFocus?.context;
        if (focused != null &&
            focused.findAncestorWidgetOfExactType<DropdownButton<String>>() !=
                null) {
          break;
        }
      }
      await wait(tester, second * 50);
      final opened = now(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(listOpen(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(listOpen(), isFalse);

      await expectNextRequestAt(tester, opened.add(cycle));
    });

    testWidgets('so that no refresh interrupts a user choosing from a list '
        'opened just before it was due', (tester) async {
      await openApp(tester);
      await wait(tester, second * 58);
      await openList(tester);
      await wait(tester, second * 30);
      expect(api.calls, hasLength(1));

      await choose(tester, 'SGD');

      expect(api.currencies, ['usd', 'sgd']);
      expectSgd();
    });

    testWidgets('and refreshes all the same when the list stays open for more '
        'than 60 seconds', (tester) async {
      await openApp(tester);
      await wait(tester, second * 40);
      final opened = now(tester);
      await openList(tester);
      api.respond = newer;

      await expectNextRequestAt(tester, opened.add(cycle));

      expect(api.calls, hasLength(2));
      await closeList(tester);
      expectNewerUsd();
    });

    testWidgets('leaving a single schedule after many user actions in a row', (
      tester,
    ) async {
      await openApp(tester);
      for (var i = 0; i < 5; i++) {
        await wait(tester, second * 7);
        await tapRefresh(tester);
      }
      await pick(tester, 'SGD');
      await openList(tester);
      await closeList(tester);
      final openedLast = now(tester);
      await openList(tester);
      await closeList(tester);
      expect(api.calls, hasLength(7));

      await expectNextRequestAt(tester, openedLast.add(cycle));
      for (var i = 0; i < 3; i++) {
        await autoRefresh(tester);
      }
      expect(api.calls, hasLength(11));
      expect(api.maxPending, 1);
    });
  });

  final failures = <String, (http.Response Function(String)?, _Stall?)>{
    'the network is down': (offline, null),
    'the rate limit is hit': (
      (_) => http.Response('Too Many Requests', 429),
      null,
    ),
    'the server fails': ((_) => http.Response('boom', 500), null),
    'the answer is unusable': ((_) => http.Response('<html>', 200), null),
    'the request times out': (null, _Stall.headers),
  };

  group('F8 a failed auto refresh is silent', () {
    for (final MapEntry(key: name, value: (answer, stall))
        in failures.entries) {
      testWidgets('keeps the prices and shows no error bar when $name', (
        tester,
      ) async {
        await openApp(tester);
        api
          ..respond = answer ?? ok
          ..stall = stall;
        wall = DateTime(2026, 12, 24, 14, 6);

        await autoRefresh(tester);
        for (var i = 0; i < 31; i++) {
          await wait(tester, second);
        }
        await tester.pumpAndSettle();

        expect(api.calls, hasLength(2));
        expect(errorNotice, findsNothing);
        expect(retry, findsNothing);
        expectUsd();
        expect(label('24 Dec, 14:05'), findsOneWidget);
        expect(progressBar, findsNothing);
        expect(refreshEnabled(tester), isTrue);
        expect(pickerEnabled(tester), isTrue);
      });
    }

    testWidgets('stays silent over many failures and recovers by itself', (
      tester,
    ) async {
      await openApp(tester);
      api.respond = offline;
      wall = DateTime(2026, 12, 24, 14, 6);
      for (var i = 0; i < 4; i++) {
        await autoRefresh(tester);
        expect(errorNotice, findsNothing);
        expectUsd();
        expect(label('24 Dec, 14:05'), findsOneWidget);
      }
      api.respond = newer;
      wall = DateTime(2026, 12, 24, 14, 10);

      await autoRefresh(tester);

      expectNewerUsd();
      expect(label('24 Dec, 14:10'), findsOneWidget);
      expect(errorNotice, findsNothing);
    });

    testWidgets('hides the error bar of the failed start, adds none, and keeps '
        '? for a currency never loaded', (tester) async {
      api.respond = offline;
      await openApp(tester);
      expect(find.text(offlineMessage), findsOneWidget);
      expect(retry, findsOneWidget);
      await wait(tester, second * 55);
      expect(find.text(offlineMessage), findsOneWidget);

      await autoRefresh(tester);

      expect(errorNotice, findsNothing);
      expectCards('?', '?', '?', 'USD');
      expect(anyLabel, findsNothing);
    });

    testWidgets('fills the cards by itself once the network is back after a '
        'failed start', (tester) async {
      api.respond = offline;
      await openApp(tester);
      api.respond = ok;
      wall = DateTime(2026, 12, 24, 14, 6);

      await autoRefresh(tester);

      expectUsd();
      expect(errorNotice, findsNothing);
      expect(label('24 Dec, 14:06'), findsOneWidget);
    });

    testWidgets('hides the error bar of a failed Refresh and adds none', (
      tester,
    ) async {
      await openApp(tester);
      api.respond = offline;
      await tapRefresh(tester);
      expect(find.text(offlineMessage), findsOneWidget);

      await autoRefresh(tester);

      expect(errorNotice, findsNothing);
      expectUsd();
    });
  });

  group('F8 a failure the user asked for still shows the error bar', () {
    Future<void> failSilently(WidgetTester tester) async {
      await openApp(tester);
      api.respond = offline;
      await autoRefresh(tester);
      expect(errorNotice, findsNothing);
    }

    testWidgets('on Refresh right after a silent failure, and Retry on it', (
      tester,
    ) async {
      await failSilently(tester);

      await tapRefresh(tester);

      expect(find.text(offlineMessage), findsOneWidget);
      expect(retry, findsOneWidget);

      await tapRetry(tester);

      expect(find.text(offlineMessage), findsOneWidget);
      expect(retry, findsOneWidget);
      expect(api.calls, hasLength(4));
    });

    testWidgets('on picking a currency after a silent failure', (tester) async {
      await failSilently(tester);

      await pick(tester, 'SGD');

      expect(find.text(offlineMessage), findsOneWidget);
      expect(retry, findsOneWidget);
    });

    testWidgets('on a Refresh that times out after a silent failure', (
      tester,
    ) async {
      await failSilently(tester);
      api.stall = _Stall.headers;
      await tapRefresh(tester);

      await wait(tester, second * 31);
      await tester.pumpAndSettle();

      expect(find.text('Request timed out'), findsOneWidget);
    });
  });

  group('F8 the timer stops when the app closes', () {
    testWidgets('sends nothing after the screen is gone', (tester) async {
      await openApp(tester);
      await autoRefresh(tester);

      await tester.pumpWidget(const SizedBox());
      await wait(tester, cycle * 10);

      expect(api.calls, hasLength(2));
      expect(tester.takeException(), isNull);
    });

    for (final (name, answer) in [('succeeds', ok), ('fails', offline)]) {
      testWidgets('sends nothing more when closed during an auto refresh that '
          'then $name', (tester) async {
        await openApp(tester);
        api.hold = true;
        await autoRefresh(tester);

        await tester.pumpWidget(const SizedBox());
        api.release(answer);
        await wait(tester, cycle * 10);

        expect(api.calls, hasLength(2));
        expect(tester.takeException(), isNull);
      });
    }
  });
}

enum _Stall { headers, body }

/// Stands in for the network. A stalled request stays open until the app
/// aborts it, so [maxPending] shows whether two were ever open together.
class _FakeApi extends http.BaseClient {
  _FakeApi(this.respond);

  http.Response Function(String currency) respond;
  _Stall? stall;
  // While true, the next request waits for [release].
  bool hold = false;
  Completer<http.Response>? _held;
  String _heldCurrency = '';

  final calls = <({Uri url, DateTime at})>[];
  int pending = 0;
  int maxPending = 0;

  List<String?> get currencies => [
    for (final call in calls) call.url.queryParameters['vs_currencies'],
  ];

  /// Answers the held request with what [answer] says.
  void release(http.Response Function(String currency) answer) {
    final reply = _held!;
    _held = null;
    try {
      reply.complete(answer(_heldCurrency));
    } on http.ClientException catch (e) {
      reply.completeError(e);
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls.add((
      url: request.url,
      at: TestWidgetsFlutterBinding.instance.clock.now(),
    ));
    maxPending = max(maxPending, ++pending);
    final currency = request.url.queryParameters['vs_currencies'] ?? '';
    final abort = request is http.Abortable ? request.abortTrigger : null;
    switch (stall) {
      case _Stall.headers:
        final never = Completer<http.StreamedResponse>();
        unawaited(
          abort?.whenComplete(() {
            pending--;
            never.completeError(http.RequestAbortedException(request.url));
          }),
        );
        return never.future;
      case _Stall.body:
        final half = StreamController<List<int>>()..add('{"bit'.codeUnits);
        unawaited(
          abort?.whenComplete(() {
            pending--;
            half.addError(http.RequestAbortedException(request.url));
            unawaited(half.close());
          }),
        );
        return http.StreamedResponse(half.stream, 200);
      case null:
        break;
    }
    try {
      final http.Response response;
      if (hold) {
        hold = false;
        _heldCurrency = currency;
        response = await (_held = Completer<http.Response>()).future;
      } else {
        response = respond(currency);
      }
      return http.StreamedResponse(
        Stream.value(response.bodyBytes),
        response.statusCode,
        headers: response.headers,
      );
    } finally {
      pending--;
    }
  }
}
