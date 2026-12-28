import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/logging/uncaught_errors.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_console_log_level.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_file_log_level.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/log_disk.dart' show withoutColor, withoutLocation;
import '../helpers/price_card.dart';

class ProbeError {
  @override
  String toString() => 'probe went wrong';
}

/// One line of the log that opens an event: its level and what it says.
typedef _Line = ({String level, String message});

/// The log levels of F16 and the `DEBUG` lines of F15 through the real app:
/// DI graph from `init()`, only `http.Client`, `FileSystem` and `Clock` are
/// replaced. The console is the function handed to `init()`.
void main() {
  final localAppData = io.Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';
  final logFolder = '$appFolder\\logs';

  const debug = LogThreshold.debug;
  const info = LogThreshold.info;
  const warning = LogThreshold.warning;
  const error = LogThreshold.error;
  const off = LogThreshold.off;

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late DateTime clock;
  late bool offline;
  // Every URL the app asked for, in order.
  late List<Uri> requests;
  // The events the console received since the last start of the app.
  late List<String> console;

  String body(String currency) => switch (currency) {
    'usd' => fixture('coin_rates_usd.json'),
    'sgd' =>
      '{"bitcoin":{"sgd":43210.75},"ethereum":{"sgd":1350.5},'
          '"litecoin":{"sgd":36.25}}',
    _ =>
      '{"bitcoin":{"$currency":37123.4},"ethereum":{"$currency":1170.8},'
          '"litecoin":{"$currency":31.15}}',
  };

  Future<void> bootApp({bool withConsole = true}) async {
    final events = <String>[];
    console = events;
    await init(console: withConsole ? events.add : null);
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => faulty);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => clock,
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        requests.add(request.url);
        if (offline) throw http.ClientException('Failed host lookup');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(body(currency), 200);
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    faulty = FaultyFileSystem(disk, folder: logFolder);
    clock = DateTime(2026, 12, 28, 14, 5, 32, 123);
    offline = false;
    requests = [];
    await bootApp();
  });

  tearDown(() => sl.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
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

  /// Closes the app and opens it again on the same disk.
  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    await sl.reset();
    clock = clock.add(const Duration(minutes: 1));
    requests.clear();
    await bootApp();
    await openApp(tester);
  }

  /// What a pick on the file level control will do.
  Future<void> chooseFileLevel(WidgetTester tester, LogThreshold level) async {
    sl<AppLogger>().setFileLevel(level);
    var saved = false;
    unawaited(sl<SaveFileLogLevel>()(level).then((_) => saved = true));
    await settle(tester);
    expect(saved, isTrue, reason: 'saving the file level never finished');
  }

  /// What a pick on the console level panel will do.
  Future<void> chooseConsoleLevel(
    WidgetTester tester,
    LogThreshold level,
  ) async {
    sl<AppLogger>().setConsoleLevel(level);
    var saved = false;
    unawaited(sl<SaveConsoleLogLevel>()(level).then((_) => saved = true));
    await settle(tester);
    expect(saved, isTrue, reason: 'saving the console level never finished');
  }

  void writeStore(String content) {
    disk.file(storeFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  /// The file 1.3.0 wrote, plus the saved levels when given.
  Map<String, Object> storeContent({
    String currency = 'SGD',
    Object? fileLevel,
    Object? consoleLevel,
  }) => {
    'selected_currency': currency,
    'rates': {
      'SGD': {
        'loaded_at': '2026-12-27T03:00:00.000Z',
        'prices': {'BTC': 41000.5, 'ETH': 1300.5, 'LTC': 33.5},
      },
    },
    'log_level': ?fileLevel,
    'console_log_level': ?consoleLevel,
  };

  void seedLevels({
    LogThreshold? file,
    LogThreshold? console,
    String currency = 'USD',
  }) => writeStore(
    jsonEncode(
      storeContent(
        currency: currency,
        fileLevel: file?.name,
        consoleLevel: console?.name,
      ),
    ),
  );

  Map<String, Object?> store() =>
      jsonDecode(disk.file(storeFile).readAsStringSync())
          as Map<String, Object?>;

  List<String> logNames() {
    final directory = disk.directory(logFolder);
    if (!directory.existsSync()) return [];
    return [
      for (final entity in directory.listSync())
        if (entity is File) entity.basename,
    ]..sort();
  }

  String logText() => [
    for (final name in logNames())
      disk.file('$logFolder\\$name').readAsStringSync(),
  ].join();

  final lineStart = RegExp(
    r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} '
    r'(DEBUG|INFO|WARNING|ERROR) +(.*)',
  );

  /// The events among [texts]; lines of stack traces are left out.
  List<_Line> parse(Iterable<String> texts) => [
    for (final text in texts)
      if (lineStart.firstMatch(withoutLocation(withoutColor(text)))
          case final match?)
        (level: match[1]!, message: match[2]!),
  ];

  List<_Line> fileLines() => parse(const LineSplitter().convert(logText()));

  List<_Line> consoleLines() => parse(console);

  Set<String> levelsOf(Iterable<_Line> lines) => {
    for (final line in lines) line.level,
  };

  List<String> messagesOf(Iterable<_Line> lines) => [
    for (final line in lines) line.message,
  ];

  List<_Line> levelChanges(List<_Line> lines) => [
    for (final line in lines)
      if (line.message.startsWith('Log level changed')) line,
  ];

  final started = 'App $appVersion started';

  /// One load that fails when the app refreshes by itself (`WARNING`) and one
  /// that fails on the Refresh button (`ERROR`).
  Future<void> failTwice(WidgetTester tester) async {
    offline = true;
    await tester.pump(const Duration(seconds: 60));
    await settle(tester);
    await tester.tap(find.byTooltip('Refresh'));
    await settle(tester);
  }

  void expectNoErrorShown(WidgetTester tester) {
    expect(find.byType(ErrorNotice), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  }

  // Which levels the events of a run have, apart from the first line.
  const written = <LogThreshold, Set<String>>{
    debug: {'DEBUG', 'INFO', 'WARNING', 'ERROR'},
    info: {'INFO', 'WARNING', 'ERROR'},
    warning: {'WARNING', 'ERROR'},
    error: {'ERROR'},
    off: {},
  };

  group('F16 what each level writes to the file', () {
    for (final MapEntry(key: level, value: expected) in written.entries) {
      testWidgets('${level.name}, saved earlier, writes exactly its own and '
          'the more serious lines from the first one on', (tester) async {
        seedLevels(file: level, console: off);

        await openApp(tester);
        await failTwice(tester);

        if (level == off) {
          expect(logNames(), isEmpty);
          return;
        }
        final lines = fileLines();
        expect(lines.first, (level: 'INFO', message: started));
        expect(levelsOf(lines.skip(1)), expected, reason: logText());
      });

      testWidgets('${level.name}, picked while the app runs, applies to the '
          'very next event', (tester) async {
        // Start from another level, so that the pick is a change.
        seedLevels(file: level == info ? debug : info, console: off);
        await openApp(tester);

        await chooseFileLevel(tester, level);
        final before = fileLines().length;
        await tester.tap(find.byTooltip('Refresh'));
        await settle(tester);
        await failTwice(tester);

        final after = fileLines().sublist(before);
        expect(levelsOf(after), expected, reason: logText());
      });
    }

    testWidgets('opens the next file with its first line even at Error', (
      tester,
    ) async {
      seedLevels(file: error, console: off);
      await openApp(tester);
      final first = logNames().single;

      clock = DateTime(2026, 12, 29, 0, 0, 5);
      offline = true;
      await tester.tap(find.byTooltip('Refresh'));
      await settle(tester);

      expect(logNames(), hasLength(2));
      final next = parse(
        disk.file('$logFolder\\${logNames().last}').readAsLinesSync(),
      );
      expect(next.first.level, 'INFO');
      expect(next.first.message, contains(appVersion));
      expect(next.first.message, contains(first));
      expect(levelsOf(next.skip(1)), {'ERROR'});
    });
  });

  group('F16 the line of a level change', () {
    const changes = <(LogThreshold, LogThreshold, String)>[
      (info, debug, 'Log level changed from Info to Debug'),
      (debug, info, 'Log level changed from Debug to Info'),
      (info, warning, 'Log level changed from Info to Warning'),
      (warning, error, 'Log level changed from Warning to Error'),
      (error, warning, 'Log level changed from Error to Warning'),
    ];
    for (final (from, to, message) in changes) {
      testWidgets('is written once as INFO from ${from.name} to ${to.name}', (
        tester,
      ) async {
        seedLevels(file: from, console: off);
        await openApp(tester);

        await chooseFileLevel(tester, to);

        expect(levelChanges(fileLines()), [(level: 'INFO', message: message)]);
      });
    }

    testWidgets('is not written when the level in use is picked again', (
      tester,
    ) async {
      await openApp(tester);

      await chooseFileLevel(tester, info);

      expect(levelChanges(fileLines()), isEmpty);
    });

    for (final from in [debug, info, warning, error]) {
      testWidgets('is the last line when ${from.name} is turned Off', (
        tester,
      ) async {
        seedLevels(file: from, console: off);
        await openApp(tester);

        await chooseFileLevel(tester, off);
        final text = logText();
        await tester.tap(find.byTooltip('Refresh'));
        await settle(tester);
        await failTwice(tester);

        final last = fileLines().last;
        final name = '${from.name[0].toUpperCase()}${from.name.substring(1)}';
        expect(last, (
          level: 'INFO',
          message: 'Log level changed from $name to Off',
        ));
        expect(logText(), text, reason: 'something was written while Off');
      });
    }

    testWidgets('goes to the same file when logging is turned Off and on '
        'again, without the events in between', (tester) async {
      await openApp(tester);
      final name = logNames().single;
      await chooseFileLevel(tester, off);
      final atOff = fileLines().length;
      offline = true;
      await tester.tap(find.byTooltip('Refresh'));
      await settle(tester);

      await chooseFileLevel(tester, info);

      expect(logNames(), [name]);
      expect(fileLines().sublist(atOff), [
        (level: 'INFO', message: 'Log level changed from Off to Info'),
      ]);
    });

    testWidgets('keeps every change in order when picks follow each other at '
        'once, and the last one is remembered', (tester) async {
      await openApp(tester);

      var saved = 0;
      for (final level in [debug, error, off, warning]) {
        sl<AppLogger>().setFileLevel(level);
        unawaited(sl<SaveFileLogLevel>()(level).then((_) => saved++));
      }
      await settle(tester);

      expect(saved, 4);
      expect(messagesOf(levelChanges(fileLines())), [
        'Log level changed from Info to Debug',
        'Log level changed from Debug to Error',
        'Log level changed from Error to Off',
        'Log level changed from Off to Warning',
      ]);
      expect(store()['log_level'], 'warning');
    });
  });

  group('F16 opening the app at Off', () {
    testWidgets('creates no log file, whatever happens', (tester) async {
      seedLevels(file: off, console: off);

      await openApp(tester);
      await failTwice(tester);

      expect(logNames(), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('creates the file when another level is picked', (
      tester,
    ) async {
      seedLevels(file: off, console: off);
      await openApp(tester);

      await chooseFileLevel(tester, info);

      expect(logNames(), hasLength(1));
      final lines = fileLines();
      expect(lines.first, (level: 'INFO', message: started));
      expect(messagesOf(lines.skip(1)), ['Log level changed from Off to Info']);
    });

    testWidgets('still deletes the logs older than five days', (tester) async {
      for (var day = 1; day <= 6; day++) {
        disk.file('$logFolder\\2026-01-0${day}_080000.log')
          ..createSync(recursive: true)
          ..writeAsStringSync('old\n');
      }
      disk.file('$logFolder\\note.txt').writeAsStringSync('mine');
      seedLevels(file: off);

      await openApp(tester);

      expect(logNames(), [
        '2026-01-03_080000.log',
        '2026-01-04_080000.log',
        '2026-01-05_080000.log',
        '2026-01-06_080000.log',
        'note.txt',
      ]);
    });
  });

  group('F16 the levels are remembered', () {
    for (final level in [debug, warning, error, off]) {
      testWidgets('the file level ${level.name} is used again from the first '
          'line', (tester) async {
        await openApp(tester);
        await chooseFileLevel(tester, level);
        final earlier = logNames();

        await reopenApp(tester);
        await failTwice(tester);

        final added = [
          for (final name in logNames())
            if (!earlier.contains(name)) name,
        ];
        if (level == off) {
          expect(added, isEmpty);
          return;
        }
        final lines = parse(
          disk.file('$logFolder\\${added.single}').readAsLinesSync(),
        );
        expect(lines.first, (level: 'INFO', message: started));
        expect(levelsOf(lines.skip(1)), written[level]);
      });
    }

    testWidgets('the console level is kept apart from the file level', (
      tester,
    ) async {
      await openApp(tester);
      await chooseFileLevel(tester, debug);
      await chooseConsoleLevel(tester, error);

      await reopenApp(tester);
      await failTwice(tester);

      expect(levelsOf(consoleLines()), {'ERROR'});
      expect(levelsOf(fileLines()), contains('DEBUG'));
      expect(store()['log_level'], 'debug');
      expect(store()['console_log_level'], 'error');
    });

    final unreadable = <String, String>{
      'nothing was ever saved': '{"selected_currency":"USD"}',
      'the values are not levels':
          '{"log_level":"verbose","console_log_level":""}',
      'the values are numbers': '{"log_level":0,"console_log_level":4}',
      'the values are null or a list':
          '{"log_level":null,"console_log_level":["debug"]}',
      'the file is not JSON': '{"log_level":"debug",',
      'the file holds a list': '["debug"]',
    };
    for (final MapEntry(key: name, value: content) in unreadable.entries) {
      testWidgets('both are Info when $name', (tester) async {
        writeStore(content);

        await openApp(tester);

        for (final lines in [fileLines(), consoleLines()]) {
          expect(messagesOf(lines), contains(started));
          expect(levelsOf(lines), contains('INFO'));
          expect(levelsOf(lines), isNot(contains('DEBUG')));
        }
        expectNoErrorShown(tester);
      });
    }

    testWidgets('a bad console level does not lose the file level', (
      tester,
    ) async {
      writeStore('{"log_level":"debug","console_log_level":"loud"}');

      await openApp(tester);

      expect(levelsOf(fileLines()), contains('DEBUG'));
      expect(levelsOf(consoleLines()), isNot(contains('DEBUG')));
      expect(levelsOf(consoleLines()), contains('INFO'));
    });

    testWidgets('a level that cannot be saved still applies until the app is '
        'closed, with no error shown', (tester) async {
      seedLevels(file: info, console: off);
      final before = disk.file(storeFile).readAsStringSync();
      faulty = FaultyFileSystem(disk, folder: storeFile)
        ..fault = DiskFault.writeFails;
      await openApp(tester);

      await chooseFileLevel(tester, debug);
      await tester.tap(find.byTooltip('Refresh'));
      await settle(tester);

      expect(levelsOf(fileLines()), contains('DEBUG'));
      expect(disk.file(storeFile).readAsStringSync(), before);
      expectNoErrorShown(tester);

      faulty.fault = DiskFault.none;
      await reopenApp(tester);
      final latest = parse(
        disk.file('$logFolder\\${logNames().last}').readAsLinesSync(),
      );
      expect(levelsOf(latest), isNot(contains('DEBUG')));
    });

    testWidgets('a disk that hangs on the saved file holds the app back at '
        'most 5 seconds, then USD and Info, without overwriting the choices', (
      tester,
    ) async {
      seedLevels(file: debug, console: warning, currency: 'SGD');
      faulty = FaultyFileSystem(disk, folder: storeFile)
        ..fault = DiskFault.hangs;

      MyApp? app;
      unawaited(createApp().then((value) => app = value));
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(app, isNotNull, reason: 'still closed after 5 seconds');
      await tester.pumpWidget(app!);
      await settle(tester);

      expect(
        find.descendant(of: currencyButton, matching: find.text('USD')),
        findsOneWidget,
      );
      expect(requests.map((url) => url.queryParameters['vs_currencies']), [
        'usd',
      ]);
      expect(messagesOf(fileLines()), contains(started));
      expect(levelsOf(fileLines()), isNot(contains('DEBUG')));
      expect(messagesOf(consoleLines()), contains(started));
      expect(levelsOf(consoleLines()), isNot(contains('DEBUG')));
      expect(find.byType(SnackBar), findsNothing);

      // The disk comes back and does all it was asked to.
      faulty.fault = DiskFault.none;
      faulty.releaseHung();
      await settle(tester);

      expect(store()['selected_currency'], 'SGD');
      expect(store()['log_level'], 'debug');
      expect(store()['console_log_level'], 'warning');
    });
  });

  group('F6 F7 F16 the saved file keeps everything', () {
    testWidgets('a file written by 1.3.0 gives its currency and prices, at '
        'Info', (tester) async {
      writeStore(jsonEncode(storeContent()));
      offline = true;

      await openApp(tester);

      expect(priceCard('BTC', '41,000.50', 'SGD'), findsOneWidget);
      expect(priceCard('ETH', '1,300.50', 'SGD'), findsOneWidget);
      expect(priceCard('LTC', '33.50', 'SGD'), findsOneWidget);
      expect(messagesOf(fileLines()), contains(started));
      expect(levelsOf(fileLines()), isNot(contains('DEBUG')));
    });

    testWidgets('saving the levels keeps the currency and prices of 1.3.0', (
      tester,
    ) async {
      final old = storeContent();
      writeStore(jsonEncode(old));
      offline = true;
      await openApp(tester);

      await chooseFileLevel(tester, warning);
      await chooseConsoleLevel(tester, error);

      expect(store()['selected_currency'], 'SGD');
      expect(store()['rates'], old['rates']);
      expect(store()['log_level'], 'warning');
      expect(store()['console_log_level'], 'error');

      await reopenApp(tester);

      expect(priceCard('BTC', '41,000.50', 'SGD'), findsOneWidget);
    });

    testWidgets('picking a currency and saving its prices keeps the levels', (
      tester,
    ) async {
      seedLevels(file: warning, console: error);
      await openApp(tester);

      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
      expect(store()['selected_currency'], 'SGD');
      expect(store()['log_level'], 'warning');
      expect(store()['console_log_level'], 'error');
    });

    testWidgets('a currency and both levels saved at the same moment are all '
        'kept', (tester) async {
      await openApp(tester);

      await tester.tap(currencyButton);
      await tester.pump();
      await tester.tap(currencyTile('SGD'));
      var saved = 0;
      unawaited(sl<SaveFileLogLevel>()(debug).then((_) => saved++));
      unawaited(sl<SaveConsoleLogLevel>()(error).then((_) => saved++));
      await settle(tester);

      expect(saved, 2);
      expect(store()['selected_currency'], 'SGD');
      expect(store()['log_level'], 'debug');
      expect(store()['console_log_level'], 'error');
      expect((store()['rates']! as Map).keys, contains('SGD'));
    });
  });

  group('F15 the DEBUG lines', () {
    testWidgets('give the URL of each request and the status and length of '
        'each successful response', (tester) async {
      seedLevels(file: debug);
      await openApp(tester);

      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expect(requests, hasLength(2));
      final messages = messagesOf(
        fileLines().where((line) => line.level == 'DEBUG'),
      );
      for (final url in requests) {
        expect(url.toString(), contains('%2C'));
        expect(messages, contains('GET $url'));
      }
      for (final currency in ['usd', 'sgd']) {
        final length = utf8.encode(body(currency)).length;
        expect(messages, contains('Response status 200, length $length bytes'));
      }
    });

    testWidgets('tell every read and write of local_store.json', (
      tester,
    ) async {
      seedLevels(file: debug);
      await openApp(tester);
      expect(
        fileLines(),
        contains((level: 'DEBUG', message: 'Read local_store.json')),
      );
      final before = fileLines().length;

      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expect(
        fileLines().sublist(before),
        contains((level: 'DEBUG', message: 'Saved local_store.json')),
      );
    });

    testWidgets('hold no price and no real path of %LOCALAPPDATA%', (
      tester,
    ) async {
      seedLevels(file: debug);
      await openApp(tester);
      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);
      for (final text in [logText(), console.join('\n')]) {
        expect(text, isNot(contains('43210')));
        expect(text, isNot(contains('43,210')));
        expect(text, isNot(contains('46942')));
        expect(text, isNot(contains(localAppData)));
      }
    });

    testWidgets('are not written at the default level', (tester) async {
      await openApp(tester);
      await pickCurrency(tester, 'SGD');
      await settle(tester);

      expect(levelsOf(fileLines()), isNot(contains('DEBUG')));
      expect(levelsOf(consoleLines()), isNot(contains('DEBUG')));
    });
  });

  group('F16 the console of a run from source', () {
    testWidgets('gets every event once, with the same content as the file, '
        'stack traces included', (tester) async {
      seedLevels(file: debug, console: debug);
      await openApp(tester);
      await failTwice(tester);

      expect(levelsOf(consoleLines()), written[debug]);
      expect(console.where((event) => event.endsWith('\n')), isEmpty);
      expect(
        console.map((event) => '${withoutColor(event)}\n').join(),
        logText(),
      );
    });

    for (final MapEntry(key: level, value: expected) in written.entries) {
      testWidgets('at ${level.name} prints by its own level while the file is '
          'at Error', (tester) async {
        seedLevels(file: error, console: level);

        await openApp(tester);
        await failTwice(tester);

        expect(levelsOf(consoleLines()), expected);
        expect(
          messagesOf(consoleLines()).contains(started),
          level == debug || level == info,
        );
        expect(levelsOf(fileLines().skip(1)), {'ERROR'});
      });

      testWidgets('at ${level.name} leaves the file at Debug untouched', (
        tester,
      ) async {
        seedLevels(file: debug, console: level);

        await openApp(tester);
        await failTwice(tester);

        expect(levelsOf(consoleLines()), expected);
        expect(levelsOf(fileLines()), written[debug]);
      });

      testWidgets('at ${level.name} prints the file level change as an '
          'ordinary INFO line', (tester) async {
        seedLevels(file: info, console: level);
        await openApp(tester);

        await chooseFileLevel(tester, warning);
        await chooseFileLevel(tester, off);

        expect(
          messagesOf(levelChanges(consoleLines())),
          level == debug || level == info
              ? [
                  'Log level changed from Info to Warning',
                  'Log level changed from Warning to Off',
                ]
              : isEmpty,
        );
        expect(levelChanges(fileLines()), hasLength(2));
      });
    }

    testWidgets('keeps printing when the file is Off', (tester) async {
      seedLevels(file: off, console: debug);

      await openApp(tester);

      expect(messagesOf(consoleLines()), contains(started));
      expect(levelsOf(consoleLines()), containsAll(['DEBUG', 'INFO']));
      expect(logNames(), isEmpty);
    });

    testWidgets('takes a new console level at once and writes no line about '
        'it to the file', (tester) async {
      await openApp(tester);

      await chooseConsoleLevel(tester, debug);
      console.clear();
      await tester.tap(find.byTooltip('Refresh'));
      await settle(tester);
      expect(levelsOf(consoleLines()), contains('DEBUG'));

      await chooseConsoleLevel(tester, off);
      console.clear();
      await failTwice(tester);
      expect(console, isEmpty);

      expect(levelChanges(fileLines()), isEmpty);
      expect(levelsOf(fileLines()), isNot(contains('DEBUG')));
    });

    testWidgets('keeps printing when the log file cannot be written', (
      tester,
    ) async {
      faulty.fault = DiskFault.writeFails;

      await openApp(tester);
      await failTwice(tester);

      expect(messagesOf(consoleLines()), contains(started));
      expect(levelsOf(consoleLines()), written[info]);
      expect(logNames(), isEmpty);
    });

    testWidgets('keeps printing when writing the log file hangs', (
      tester,
    ) async {
      faulty.fault = DiskFault.hangs;

      await openApp(tester);
      await failTwice(tester);

      expect(messagesOf(consoleLines()), contains(started));
      expect(levelsOf(consoleLines()), written[info]);

      faulty.fault = DiskFault.none;
      // Past the time the logger waits for a write, so no timer is left.
      await tester.pump(const Duration(seconds: 31));
      await settle(tester);
    });

    testWidgets('gets nothing in a release build, even with Debug saved', (
      tester,
    ) async {
      seedLevels(file: debug, console: debug);
      await sl.reset();
      await bootApp(withConsole: false);
      final printed = <String>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
      try {
        await runZoned(
          () async {
            await openApp(tester);
            await failTwice(tester);
          },
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, line) => printed.add(line),
          ),
        );
      } finally {
        debugPrint = print;
      }

      expect(printed, isEmpty);
      expect(levelsOf(fileLines()), written[debug]);
    });
  });

  group('F16 an error nobody caught', () {
    final stack = StackTrace.fromString(
      '#0      probeOne (package:probe/probe.dart:1:2)',
    );

    /// Opens the app as `main()` does, lets [raise] fail, and returns how
    /// often Flutter and the engine would print that error.
    Future<int> timesFlutterPrints(
      WidgetTester tester,
      int Function(int Function() frameworkPrints) raise,
    ) async {
      final onFlutterError = FlutterError.onError;
      final onPlatformError = PlatformDispatcher.instance.onError;
      var presented = 0;
      var times = 0;
      FlutterError.onError = (_) => presented++;
      PlatformDispatcher.instance.onError = (_, _) => false;
      try {
        logUncaughtErrors(sl<AppLogger>());
        await openApp(tester);
        console.clear();
        times = raise(() => presented);
        await settle(tester);
      } finally {
        FlutterError.onError = onFlutterError;
        PlatformDispatcher.instance.onError = onPlatformError;
      }
      return times;
    }

    final sources = <String, int Function(int Function())>{
      'reported by the framework': (presented) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: ProbeError(), stack: stack),
        );
        return presented();
      },
      'thrown asynchronously': (_) {
        final handled = PlatformDispatcher.instance.onError!(
          ProbeError(),
          stack,
        );
        // Unhandled: the engine prints it itself.
        return handled ? 0 : 1;
      },
    };

    for (final MapEntry(key: source, value: raise) in sources.entries) {
      for (final level in LogThreshold.values) {
        testWidgets('$source shows once on the console at ${level.name}', (
          tester,
        ) async {
          seedLevels(file: level, console: level);

          final byFlutter = await timesFlutterPrints(tester, raise);

          final byLog = console
              .where((event) => event.contains('probe went wrong'))
              .length;
          expect(byFlutter + byLog, 1);
          // In the form Flutter prints it, not as a line of the log.
          expect(byLog, 0);
          expect(
            fileLines().where(
              (line) => line.message.startsWith('Uncaught error: ProbeError: '),
            ),
            hasLength(level == off ? 0 : 1),
          );
        });
      }
    }

    testWidgets('goes to the file and is printed nowhere in a release build', (
      tester,
    ) async {
      final onFlutterError = FlutterError.onError;
      final onPlatformError = PlatformDispatcher.instance.onError;
      var presented = 0;
      var handled = false;
      FlutterError.onError = (_) => presented++;
      PlatformDispatcher.instance.onError = (_, _) => false;
      try {
        logUncaughtErrors(sl<AppLogger>(), printsToConsole: false);
        await openApp(tester);
        console.clear();
        FlutterError.reportError(
          FlutterErrorDetails(exception: ProbeError(), stack: stack),
        );
        handled = PlatformDispatcher.instance.onError!(ProbeError(), stack);
        await settle(tester);
      } finally {
        FlutterError.onError = onFlutterError;
        PlatformDispatcher.instance.onError = onPlatformError;
      }

      expect(presented, 0, reason: 'Flutter printed it');
      expect(handled, isTrue, reason: 'the engine prints what is not handled');
      expect(console, isEmpty);
      expect(
        fileLines().where(
          (line) => line.message.startsWith('Uncaught error: ProbeError: '),
        ),
        hasLength(2),
      );
    });
  });
}
