import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/log_disk.dart' show withoutLocation;
import '../helpers/price_card.dart';

/// One event of the log, and where its first line is.
typedef Event = ({String level, String message, int at});

/// F15, the price loads and the original errors, through the real app: DI graph
/// from `init()`, only `http.Client`, `FileSystem` and `Clock` are replaced.
void main() {
  final localAppData = io.Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final logFolder = '$appFolder\\logs';
  final storePath = '$appFolder\\local_store.json';
  final eventLine = RegExp(
    r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} '
    r'(\w+) +(.*)$',
  );

  // Prices whose digits appear nowhere else in a log.
  const prices = [98765.5, 8642.25, 753.75];
  const priceTexts = ['98765', '98,765', '8642', '8,642', '753.75'];

  late MemoryFileSystem disk;
  late FaultyFileSystem store;
  late DateTime clock;
  late List<String> sent;

  /// What the next requests get; [okResponse] unless a test says otherwise.
  late Future<http.StreamedResponse> Function(String currency) respond;

  /// Completes when the app cancels the last request.
  Future<void>? cancelled;

  /// What reading `local_store.json` throws, if anything.
  Object? readFault;

  http.StreamedResponse streamed(
    List<int> bytes, {
    int status = 200,
    String? contentType = 'application/json; charset=utf-8',
  }) => http.StreamedResponse(
    Stream.value(bytes),
    status,
    headers: {'content-type': ?contentType},
  );

  String ratesJson(String currency) => jsonEncode({
    'bitcoin': {currency: prices[0]},
    'ethereum': {currency: prices[1]},
    'litecoin': {currency: prices[2]},
  });

  Future<http.StreamedResponse> okResponse(String currency) async =>
      streamed(utf8.encode(ratesJson(currency)));

  /// The request takes [milliseconds] and then ends as [result] says.
  void after(
    int milliseconds,
    Future<http.StreamedResponse> Function(String currency) result,
  ) {
    respond = (currency) {
      clock = clock.add(Duration(milliseconds: milliseconds));
      return result(currency);
    };
  }

  void succeedAfter(int milliseconds) => after(milliseconds, okResponse);

  void throwAfter(int milliseconds, Object error) =>
      after(milliseconds, (_) async => throw error);

  void answerAfter(
    int milliseconds,
    List<int> bytes, {
    int status = 200,
    String? contentType = 'application/json; charset=utf-8',
  }) => after(
    milliseconds,
    (_) async => streamed(bytes, status: status, contentType: contentType),
  );

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => store);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => clock,
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => _FakeClient((request) {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        sent.add(currency);
        cancelled = request is http.Abortable ? request.abortTrigger : null;
        return respond(currency);
      }),
    );
  }

  setUp(() async {
    readFault = null;
    cancelled = null;
    disk = MemoryFileSystem(
      style: FileSystemStyle.windows,
      opHandle: (path, operation) {
        final fault = readFault;
        if (fault != null &&
            operation == FileSystemOp.read &&
            path.endsWith('local_store.json')) {
          throw fault;
        }
      },
    );
    store = FaultyFileSystem(disk, folder: storePath);
    clock = DateTime(2026, 12, 28, 14, 5, 32, 123);
    sent = [];
    respond = okResponse;
    await bootApp();
  });

  tearDown(() => sl.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  Future<void> openApp(WidgetTester tester) async {
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    expect(app, isNotNull, reason: 'the app did not open');
    await tester.pumpWidget(app!);
    await settle(tester);
  }

  /// Closes the app and opens it again, a minute later, on the same disk.
  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    await sl.reset();
    clock = clock.add(const Duration(minutes: 1));
    await bootApp();
    await openApp(tester);
  }

  Future<void> tapRefresh(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Refresh'));
    await settle(tester);
  }

  Future<void> waitForAutoRefresh(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 60));
    await settle(tester);
  }

  /// Every line of every log file, oldest file first.
  List<String> lines() {
    final files = [
      for (final entity in disk.directory(logFolder).listSync())
        if (entity is File) entity,
    ]..sort((a, b) => a.basename.compareTo(b.basename));
    return [
      for (final file in files)
        ...const LineSplitter().convert(
          withoutLocation(file.readAsStringSync()),
        ),
    ];
  }

  String wholeLog() => lines().join('\n');

  List<Event> events() => [
    for (final (at, line) in lines().indexed)
      if (eventLine.firstMatch(line) case final match?)
        (level: match[1]!, message: match[2]!, at: at),
  ];

  List<Event> startingWith(String prefix) => [
    for (final event in events())
      if (event.message.startsWith(prefix)) event,
  ];

  /// The events about loading prices, as `LEVEL message` without the error.
  List<String> loads() => [
    for (final event in events())
      if (event.message.startsWith('Load'))
        '${event.level} '
            '${RegExp(r'^\w+ \w+( failed)? (in|after) \d+ ms').stringMatch(event.message)}',
  ];

  /// The single event of a failed load.
  Event failedLoad() {
    final found = startingWith('Loading ');
    expect(found, hasLength(1), reason: wholeLog());
    return found.single;
  }

  void expectStackTraceBelow(Event event) {
    final all = lines();
    expect(all.length, greaterThan(event.at + 1), reason: wholeLog());
    expect(eventLine.hasMatch(all[event.at + 1]), isFalse, reason: wholeLog());
    expect(all[event.at + 1], contains('#0'), reason: wholeLog());
  }

  int occurrences(String text) => text.allMatches(wholeLog()).length;

  /// The user sees the sentence of F5 and nothing technical.
  void expectOnlyMessage(String message) {
    expect(find.text(message), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    for (final detail in ['Exception', 'Error', '429', '503', 'probe']) {
      expect(find.textContaining(detail), findsNothing, reason: detail);
    }
  }

  void expectPrices(String currency) {
    expect(priceCard('BTC', '98,765.50', currency), findsOneWidget);
    expect(priceCard('ETH', '8,642.25', currency), findsOneWidget);
    expect(priceCard('LTC', '753.75', currency), findsOneWidget);
  }

  group('F15 every price load is logged', () {
    testWidgets('writes the currency and the milliseconds of a load that '
        'succeeded at app start as INFO', (tester) async {
      succeedAfter(812);

      await openApp(tester);

      expectPrices('USD');
      final found = startingWith('Load');
      expect(
        [for (final e in found) '${e.level} ${e.message}'],
        ['INFO Loaded USD in 812 ms'],
      );
    });

    testWidgets('writes every load the user or the timer starts, each with its '
        'own time and currency', (tester) async {
      succeedAfter(101);
      await openApp(tester);
      succeedAfter(202);
      await tapRefresh(tester);
      succeedAfter(303);
      await pickCurrency(tester, 'SGD');
      await settle(tester);
      succeedAfter(404);
      await waitForAutoRefresh(tester);

      expect(loads(), [
        'INFO Loaded USD in 101 ms',
        'INFO Loaded USD in 202 ms',
        'INFO Loaded SGD in 303 ms',
        'INFO Loaded SGD in 404 ms',
      ]);
    });

    testWidgets('writes a failure at app start, after Retry, Refresh and a '
        'currency change as ERROR, and after an auto refresh as WARNING', (
      tester,
    ) async {
      final offline = http.ClientException('probe offline');
      throwAfter(11, offline);
      await openApp(tester);
      throwAfter(22, offline);
      await tester.tap(find.text('Retry'));
      await settle(tester);
      throwAfter(33, offline);
      await tapRefresh(tester);
      throwAfter(44, offline);
      await pickCurrency(tester, 'SGD');
      await settle(tester);
      throwAfter(55, offline);
      await waitForAutoRefresh(tester);

      expect(sent, hasLength(5));
      expect(loads(), [
        'ERROR Loading USD failed after 11 ms',
        'ERROR Loading USD failed after 22 ms',
        'ERROR Loading USD failed after 33 ms',
        'ERROR Loading SGD failed after 44 ms',
        'WARNING Loading SGD failed after 55 ms',
      ]);
      // One original error per request, and none of them twice.
      expect(occurrences('ClientException: probe offline'), 5);
    });

    testWidgets('logs a failure of the user again as ERROR after an auto '
        'refresh failed', (tester) async {
      await openApp(tester);
      throwAfter(66, http.ClientException('probe offline'));
      await waitForAutoRefresh(tester);
      throwAfter(77, http.ClientException('probe offline'));
      await tapRefresh(tester);

      expect(loads().skip(1), [
        'WARNING Loading USD failed after 66 ms',
        'ERROR Loading USD failed after 77 ms',
      ]);
    });
  });

  group('F15 the original error of each way a load fails (F5 unchanged)', () {
    final cases = <({String name, Object error, String logged, String shown})>[
      (
        name: 'the client cannot send the request',
        error: http.ClientException('probe: Failed host lookup'),
        logged: ': ClientException: ClientException: probe: Failed host lookup',
        shown: 'No internet connection',
      ),
      (
        name: 'the socket fails',
        error: const io.SocketException('probe: connection refused'),
        logged: ': SocketException: SocketException: probe: connection refused',
        shown: 'No internet connection',
      ),
      (
        name: 'something nobody expected is thrown',
        error: StateError('probe bug'),
        logged: ': StateError: Bad state: probe bug',
        shown: 'Failed to load coin rates',
      ),
    ];

    for (final c in cases) {
      testWidgets(
        'logs the original error and its stack trace when ${c.name}',
        (tester) async {
          throwAfter(812, c.error);

          await openApp(tester);

          expectOnlyMessage(c.shown);
          final event = failedLoad();
          expect(event.level, 'ERROR');
          expect(
            event.message,
            startsWith('Loading USD failed after 812 ms${c.logged}'),
          );
          expectStackTraceBelow(event);
        },
      );
    }

    // A real client ends a cancelled request with RequestAbortedException.
    // The reason the app gave up is what the log must name, and only once.
    testWidgets('logs a TimeoutException when no answer comes in 30 seconds', (
      tester,
    ) async {
      after(30000, (_) {
        final never = Completer<http.StreamedResponse>();
        unawaited(
          cancelled!.whenComplete(
            () => never.completeError(http.RequestAbortedException()),
          ),
        );
        return never.future;
      });
      await openApp(tester);

      await tester.pump(const Duration(seconds: 31));
      await settle(tester);

      expectOnlyMessage('Request timed out');
      final event = failedLoad();
      expect(event.level, 'ERROR');
      expect(
        event.message,
        startsWith('Loading USD failed after 30000 ms: TimeoutException: '),
      );
      expectStackTraceBelow(event);
      expect(wholeLog(), isNot(contains('RequestAbortedException')));
    });

    testWidgets('adds only the status code when the body never finishes', (
      tester,
    ) async {
      after(30000, (_) async {
        final body = StreamController<List<int>>();
        unawaited(
          cancelled!.whenComplete(() {
            body.addError(http.RequestAbortedException());
            unawaited(body.close());
          }),
        );
        return http.StreamedResponse(body.stream, 200);
      });
      await openApp(tester);

      await tester.pump(const Duration(seconds: 31));
      await settle(tester);

      expectOnlyMessage('Request timed out');
      expect(
        failedLoad().message,
        startsWith(
          'Loading USD failed after 30000 ms, status 200: TimeoutException: ',
        ),
      );
      expect(wholeLog(), isNot(contains('RequestAbortedException')));
    });

    testWidgets('adds the status code when the body breaks off', (
      tester,
    ) async {
      after(
        812,
        (_) async => http.StreamedResponse(
          Stream.error(http.ClientException('probe cut off')),
          200,
        ),
      );

      await openApp(tester);

      expectOnlyMessage('No internet connection');
      expect(
        failedLoad().message,
        startsWith(
          'Loading USD failed after 812 ms, status 200: ClientException: '
          'ClientException: probe cut off',
        ),
      );
    });

    testWidgets('writes an error text of several lines on one line', (
      tester,
    ) async {
      throwAfter(812, http.ClientException('probe one\r\n\r\nprobe two'));

      await openApp(tester);

      expect(failedLoad().message, contains('probe one probe two'));
    });
  });

  group('F15 a response that cannot be used', () {
    const statusCases = <({int status, String shown})>[
      (status: 429, shown: 'Too many requests, try again in a minute'),
      (status: 503, shown: 'Failed to load coin rates'),
    ];

    for (final c in statusCases) {
      testWidgets('logs status ${c.status} with the content type, the length '
          'and the body, and shows only the sentence of F5', (tester) async {
        const body = '<html>probe page</html>';
        answerAfter(
          812,
          utf8.encode(body),
          status: c.status,
          contentType: 'text/html; charset=utf-8',
        );

        await openApp(tester);

        expectOnlyMessage(c.shown);
        final event = failedLoad();
        expect(event.level, 'ERROR');
        expect(
          event.message,
          startsWith(
            'Loading USD failed after 812 ms, status ${c.status}, content type '
            'text/html; charset=utf-8, length ${body.length} bytes, '
            'body "$body": HttpException: ',
          ),
        );
        expectStackTraceBelow(event);
      });
    }

    final shapes = <({String name, String body})>[
      (name: 'is not JSON', body: '<html>probe portal</html>'),
      (
        name: 'lacks a coin',
        body: '{"bitcoin":{"usd":1.5},"ethereum":{"usd":2.5}}',
      ),
      (
        name: 'lacks the currency',
        body: '{"bitcoin":{},"ethereum":{},"litecoin":{}}',
      ),
      (
        name: 'has a price that is not a number',
        body:
            '{"bitcoin":{"usd":"probe"},"ethereum":{"usd":2.5},'
            '"litecoin":{"usd":3.5}}',
      ),
      (name: 'is not an object', body: '["probe"]'),
      (name: 'is empty', body: ''),
    ];

    for (final shape in shapes) {
      testWidgets('logs a 200 response that ${shape.name} with its body and a '
          'FormatException', (tester) async {
        answerAfter(812, utf8.encode(shape.body));

        await openApp(tester);

        expectOnlyMessage('Unexpected response from CoinGecko');
        final event = failedLoad();
        expect(event.level, 'ERROR');
        expect(
          event.message,
          startsWith(
            'Loading USD failed after 812 ms, status 200, content type '
            'application/json; charset=utf-8, length ${shape.body.length} '
            'bytes, body "${shape.body}": FormatException: ',
          ),
        );
        expectStackTraceBelow(event);
      });
    }

    final undecodable =
        <({String name, List<int> bytes, String type, String error})>[
          (
            name: 'body',
            bytes: [...utf8.encode('probe '), 0xff, 0xfe],
            type: 'application/json; charset=utf-8',
            error: 'FormatException: ',
          ),
          (
            name: 'content type',
            bytes: utf8.encode('probe'),
            type: 'no type at all;;',
            error: 'Invalid media type',
          ),
        ];

    for (final c in undecodable) {
      testWidgets('logs a 200 response whose ${c.name} cannot be decoded, and '
          'shows only the sentence of F5', (tester) async {
        answerAfter(812, c.bytes, contentType: c.type);

        await openApp(tester);

        expectOnlyMessage('Unexpected response from CoinGecko');
        final event = failedLoad();
        expect(event.level, 'ERROR');
        expect(
          event.message,
          startsWith(
            'Loading USD failed after 812 ms, status 200, content type '
            '${c.type}, length ${c.bytes.length} bytes, body "probe',
          ),
        );
        expect(event.message, contains(c.error));
        expectStackTraceBelow(event);
      });
    }

    testWidgets('says the content type is unknown when there is none', (
      tester,
    ) async {
      answerAfter(812, utf8.encode('probe'), status: 502, contentType: null);

      await openApp(tester);

      expect(
        failedLoad().message,
        startsWith(
          'Loading USD failed after 812 ms, status 502, content type unknown, '
          'length 5 bytes, body "probe": HttpException: ',
        ),
      );
    });

    testWidgets('logs exactly the first 200 characters on one line, and the '
        'length in bytes', (tester) async {
      final head = 'probe "quoted"\r\n\r\nnext\nlast\r${'é😀' * 40}';
      final body =
          '$head${'x' * (200 - head.runes.length)}'
          'BEYOND-THE-LIMIT\n${'y' * 300}';
      final bytes = utf8.encode(body);
      final excerpt = String.fromCharCodes(
        body.runes.take(200),
      ).replaceAll(RegExp(r'[\r\n]+'), ' ');
      answerAfter(
        812,
        bytes,
        status: 502,
        contentType: 'text/plain; charset=utf-8',
      );

      await openApp(tester);

      final event = failedLoad();
      expect(
        event.message,
        startsWith(
          'Loading USD failed after 812 ms, status 502, content type '
          'text/plain; charset=utf-8, length ${bytes.length} bytes, '
          'body "$excerpt": HttpException: ',
        ),
      );
      expect(wholeLog(), isNot(contains('BEYOND')));
    });

    testWidgets('does not write what follows the first 200 characters, not '
        'even as part of the FormatException', (tester) async {
      // Broken right after the price, where the error points.
      final body = '{"pad":"${'x' * 250}","bitcoin":{"usd":98765.5 oops';
      answerAfter(812, utf8.encode(body));

      await openApp(tester);

      expect(failedLoad().message, contains(': FormatException: '));
      expect(wholeLog(), isNot(contains('98765')));
      expect(wholeLog(), isNot(contains('oops')));
    });

    testWidgets('writes the excerpt once, in one event', (tester) async {
      answerAfter(812, utf8.encode('probe-body'), status: 500);

      await openApp(tester);

      expect(occurrences('probe-body'), 1);
    });
  });

  group('F15 errors of local_store.json', () {
    List<Event> reads() => startingWith('Could not read local_store.json');
    List<Event> saves() => startingWith('Could not save local_store.json');

    testWidgets('logs nothing when there is no file yet, nor when it works', (
      tester,
    ) async {
      await openApp(tester);
      await pickCurrency(tester, 'SGD');
      await settle(tester);
      await reopenApp(tester);

      expectPrices('SGD');
      expect(reads(), isEmpty);
      expect(saves(), isEmpty);
      expect(events().where((e) => e.level != 'INFO'), isEmpty);
    });

    final broken = <({String name, List<int> bytes})>[
      (name: 'is not JSON', bytes: utf8.encode('garbage 98765')),
      (name: 'is not a JSON object', bytes: utf8.encode('[98765]')),
      (name: 'is not UTF-8', bytes: [0xff, 0xfe, 0xfd]),
    ];

    for (final c in broken) {
      testWidgets('logs each read of a file that ${c.name} as a WARNING with '
          'its stack trace, and shows no error', (tester) async {
        disk.directory(appFolder).createSync(recursive: true);
        disk.file(storePath).writeAsBytesSync(c.bytes);

        await openApp(tester);

        expectPrices('USD');
        expect(find.text('Retry'), findsNothing);
        expect(reads(), hasLength(5), reason: wholeLog());
        expect(saves(), isEmpty, reason: wholeLog());
        for (final event in reads()) {
          expect(event.level, 'WARNING');
          expect(
            event.message,
            startsWith('Could not read local_store.json: '),
          );
          expect(event.message, contains('Exception'));
          expectStackTraceBelow(event);
        }
        // The text of the file holds prices; the log must not.
        expect(wholeLog(), isNot(contains('98765')));
      });
    }

    testWidgets('logs where the file is broken without quoting it', (
      tester,
    ) async {
      disk.directory(appFolder).createSync(recursive: true);
      disk.file(storePath).writeAsStringSync('garbage');

      await openApp(tester);

      expect(
        reads().first.message,
        'Could not read local_store.json: FormatException: '
        'FormatException: Unexpected character (at offset 0)',
      );
    });

    testWidgets('logs an IO error on reading as four failed reads and one '
        'failed save, without the real path of LOCALAPPDATA', (tester) async {
      disk.directory(appFolder).createSync(recursive: true);
      disk.file(storePath).writeAsStringSync('{}');
      readFault = FileSystemException('probe locked', storePath);

      await openApp(tester);

      expectPrices('USD');
      expect(find.text('Retry'), findsNothing);
      expect(reads(), hasLength(4), reason: wholeLog());
      expect(saves(), hasLength(1), reason: wholeLog());
      for (final event in [...reads(), ...saves()]) {
        expect(event.level, 'WARNING');
        expect(event.message, contains(': FileSystemException: '));
        expect(event.message, contains('probe locked'));
        expect(event.message, contains('%LOCALAPPDATA%'));
        expectStackTraceBelow(event);
      }
      expect(occurrences('probe locked'), 5);
      expect(
        wholeLog().toLowerCase(),
        isNot(contains(localAppData.toLowerCase())),
      );
    });

    testWidgets('logs an unexpected error of reading with its own type', (
      tester,
    ) async {
      disk.directory(appFolder).createSync(recursive: true);
      disk.file(storePath).writeAsStringSync('{}');
      readFault = StateError('probe read bug');

      await openApp(tester);

      expectPrices('USD');
      expect(reads(), hasLength(4), reason: wholeLog());
      expect(
        reads().first.message,
        startsWith(
          'Could not read local_store.json: StateError: '
          'Bad state: probe read bug',
        ),
      );
    });

    for (final fault in [DiskFault.writeFails, DiskFault.writeStopsHalfway]) {
      testWidgets('logs a save that ends in ${fault.name} as a WARNING and '
          'still shows the prices', (tester) async {
        store.fault = fault;

        await openApp(tester);

        expectPrices('USD');
        expect(find.text('Retry'), findsNothing);
        expect(saves(), hasLength(1), reason: wholeLog());
        final event = saves().single;
        expect(event.level, 'WARNING');
        expect(
          event.message,
          startsWith('Could not save local_store.json: FileSystemException: '),
        );
        expect(event.message, contains('%LOCALAPPDATA%'));
        expectStackTraceBelow(event);
        expect(
          wholeLog().toLowerCase(),
          isNot(contains(localAppData.toLowerCase())),
        );
      });
    }

    testWidgets('logs both saves that fail when a currency is picked', (
      tester,
    ) async {
      await openApp(tester);
      store.fault = DiskFault.writeFails;

      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expectPrices('SGD');
      expect(saves(), hasLength(2), reason: wholeLog());
    });
  });

  group('F15 state changes and what is not logged', () {
    /// The names of the states, without repeats in a row.
    List<String> states() {
      final names = <String>[];
      for (final event in startingWith('State changed to ')) {
        expect(event.level, 'INFO');
        final name = event.message.substring('State changed to '.length);
        if (names.isEmpty || names.last != name) names.add(name);
      }
      return names;
    }

    testWidgets('logs only the name of each state as INFO', (tester) async {
      await openApp(tester);
      expect(states(), ['CoinRatesLoading', 'CoinRatesLoaded']);

      throwAfter(5, http.ClientException('probe offline'));
      await tapRefresh(tester);

      expect(states(), [
        'CoinRatesLoading',
        'CoinRatesLoaded',
        'CoinRatesLoading',
        'CoinRatesError',
      ]);
    });

    testWidgets('writes no price, whether it was loaded, saved or restored', (
      tester,
    ) async {
      await openApp(tester);
      await tapRefresh(tester);
      await waitForAutoRefresh(tester);
      throwAfter(5, http.ClientException('probe offline'));
      await reopenApp(tester);
      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expect(startingWith('Loaded '), hasLength(3), reason: wholeLog());
      expect(startingWith('State changed to '), isNotEmpty);
      // Stack traces carry line numbers of their own, so only events count.
      for (final event in events()) {
        for (final price in priceTexts) {
          expect(event.message, isNot(contains(price)));
        }
      }
    });
  });
}

class _FakeClient extends http.BaseClient {
  _FakeClient(this._send);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) _send;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _send(request);
}
