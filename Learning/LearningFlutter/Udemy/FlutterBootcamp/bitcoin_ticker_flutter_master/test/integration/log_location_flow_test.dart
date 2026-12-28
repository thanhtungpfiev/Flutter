import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/logging/uncaught_errors.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fixtures/fixture_reader.dart';
import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/log_disk.dart';

/// One event of the log: its first line taken apart. [file], [line] and
/// [function] are null when the event has no location.
typedef _Event = ({
  String level,
  String? file,
  int? line,
  String? function,
  String message,
  int at,
});

final _eventLine = RegExp(
  r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} '
  r'(DEBUG|INFO|WARNING|ERROR) (?:\[([^\]\s:/\\]+):(\d+) ([^\]]+)\] )?(.*)$',
);

List<_Event> _parse(List<String> lines) => [
  for (final (at, text) in lines.indexed)
    if (_eventLine.firstMatch(text) case final match?)
      (
        level: match[1]!,
        file: match[2],
        line: match[3] == null ? null : int.parse(match[3]!),
        function: match[4],
        message: match[5]!,
        at: at,
      ),
];

/// Where the source files that write to the log are.
const _sources = {
  'main.dart': 'lib/main.dart',
  'coin_rates_cubit.dart':
      'lib/features/coin_rates/presentation/cubit/coin_rates_cubit.dart',
  'local_store.dart': 'lib/core/storage/local_store.dart',
  'coin_rate_remote_data_source.dart':
      'lib/features/coin_rates/data/datasources/'
      'coin_rate_remote_data_source.dart',
};

const _thisFile = 'test/integration/log_location_flow_test.dart';
const _thisName = 'log_location_flow_test.dart';

/// The text of the line of the source file that [event] points at.
String _sourceOf(_Event event) {
  final path = _sources[event.file];
  expect(path, isNotNull, reason: 'unexpected file in $event');
  final lines = io.File(path!).readAsLinesSync();
  expect(event.line, inInclusiveRange(1, lines.length), reason: '$event');
  return lines[event.line! - 1];
}

/// The number of the line of this file that ends in `// probe:[name]`.
int _probeLine(String name) {
  final lines = io.File(_thisFile).readAsLinesSync();
  final at = lines.indexWhere((line) => line.endsWith('// probe:$name'));
  expect(at, isNot(-1), reason: 'no marker $name');
  return at + 1;
}

// Functions that write to the log, each a different shape of caller.

void probeTopLevel(AppLogger logger, [String message = 'from top level']) {
  logger.log(LogLevel.info, message); // probe:top
}

void probeInClosure(AppLogger logger) {
  <int>[1].map((n) {
    logger.log(LogLevel.info, 'from a closure'); // probe:closure
    return n;
  }).toList();
}

class LogProbe {
  void method(AppLogger logger) {
    logger.log(LogLevel.info, 'from a method'); // probe:method
  }

  void methodClosure(AppLogger logger) {
    <int>[1].map((n) {
      logger.log(LogLevel.info, 'from a method closure'); // probe:mclosure
      return n;
    }).toList();
  }

  Future<void> afterAwait(AppLogger logger) async {
    await Future<void>.value();
    logger.log(LogLevel.info, 'after an await'); // probe:await
  }

  void relaying(AppLogger logger) {
    probeRelay(logger, 'relayed'); // probe:relay
  }
}

/// Writes for its caller.
void probeRelay(AppLogger logger, String message) {
  logger.log(LogLevel.info, message, forCaller: true);
}

class ProbeError {
  @override
  String toString() => 'probe went wrong';
}

Never probeThrow() {
  throw ProbeError(); // probe:throw
}

/// F17, the source location and the console colours, through the real app: DI
/// graph from `init()`, only `http.Client`, `FileSystem` and `Clock` are
/// replaced. The console is the function handed to `init()`.
void main() {
  final localAppData = io.Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';
  final appLogFolder = '$appFolder\\logs';

  const debug = LogThreshold.debug;
  const off = LogThreshold.off;

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late DateTime clock;
  late bool offline;
  late List<String> console;

  String body(String currency) => currency == 'usd'
      ? fixture('coin_rates_usd.json')
      : '{"bitcoin":{"$currency":43210.75},"ethereum":{"$currency":1350.5},'
            '"litecoin":{"$currency":36.25}}';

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
        if (offline) throw http.ClientException('probe offline');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(body(currency), 200);
      }),
    );
  }

  setUp(() async {
    disk = memoryDisk();
    faulty = FaultyFileSystem(disk, folder: appLogFolder);
    clock = DateTime(2026, 12, 28, 14, 5, 32, 123);
    offline = false;
    await bootApp();
  });

  tearDown(() => sl.reset());

  Future<void> pumpAll(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  Future<void> openApp(WidgetTester tester) async {
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await pumpAll(tester);
    expect(app, isNotNull, reason: 'the app did not open');
    await tester.pumpWidget(app!);
    await pumpAll(tester);
  }

  Future<void> tapRefresh(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Refresh'));
    await pumpAll(tester);
  }

  /// One load that fails when the app refreshes by itself (`WARNING`) and one
  /// that fails on the Refresh button (`ERROR`).
  Future<void> failTwice(WidgetTester tester) async {
    offline = true;
    await tester.pump(const Duration(seconds: 60));
    await pumpAll(tester);
    await tapRefresh(tester);
  }

  void writeStore(Map<String, Object> content) {
    disk.file(storeFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(content));
  }

  void seedLevels(LogThreshold file, LogThreshold console) => writeStore({
    'selected_currency': 'USD',
    'log_level': file.name,
    'console_log_level': console.name,
  });

  List<String> fileNames() => [
    for (final entity in disk.directory(appLogFolder).listSync())
      entity.basename,
  ]..sort();

  List<String> linesOf(String name) => const LineSplitter().convert(
    disk.file('$appLogFolder\\$name').readAsStringSync(),
  );

  String logText() => [
    for (final name in fileNames())
      disk.file('$appLogFolder\\$name').readAsStringSync(),
  ].join();

  List<String> allLines() => const LineSplitter().convert(logText());

  List<_Event> events() => _parse(allLines());

  List<_Event> startingWith(String prefix) => [
    for (final event in events())
      if (event.message.startsWith(prefix)) event,
  ];

  Set<String?> functionsOf(Iterable<_Event> found) => {
    for (final event in found) event.function,
  };

  /// Every event but the first line of a file says where it comes from.
  void expectAllLocated() {
    for (final event in events()) {
      if (event.message.startsWith('App ')) {
        expect(event.file, isNull, reason: '$event');
        expect(event.message, isNot(startsWith('[')), reason: '$event');
      } else {
        expect(event.file, endsWith('.dart'), reason: '$event\n${logText()}');
        expect(event.line, greaterThan(0), reason: '$event');
        expect(event.function, isNot(contains('<')), reason: '$event');
      }
    }
  }

  group('F17 the location of the lines the app writes', () {
    testWidgets('is on every line of all four levels, but not on the first one '
        'of the file', (tester) async {
      seedLevels(debug, off);

      await openApp(tester);
      await failTwice(tester);

      expect(
        {for (final event in events()) event.level},
        {'DEBUG', 'INFO', 'WARNING', 'ERROR'},
      );
      expect(events().first.message, 'App $appVersion started');
      expectAllLocated();
    });

    testWidgets('of a price load is the function that loads, whether it '
        'succeeds, fails on a button or fails by itself', (tester) async {
      await openApp(tester);
      await failTwice(tester);

      final loaded = startingWith('Loaded ');
      final failed = startingWith('Loading ');
      expect(loaded, isNotEmpty);
      expect([for (final e in failed) e.level], ['WARNING', 'ERROR']);
      for (final event in [...loaded, ...failed]) {
        expect(event.file, 'coin_rates_cubit.dart', reason: '$event');
        expect(event.function, 'CoinRatesCubit.fetchRates', reason: '$event');
        expect(
          _sourceOf(event),
          matches(RegExp(r'[lL]og\w*\(')),
          reason: '$event',
        );
      }
      // The stack trace of the error is still right below, as in F15.
      for (final event in failed) {
        expect(allLines()[event.at + 1], startsWith('#0'), reason: logText());
      }
    });

    testWidgets('of a state change is the line that emits the state, never '
        'onChange', (tester) async {
      await openApp(tester);
      await failTwice(tester);

      final changes = startingWith('State changed to ');
      expect(changes, isNotEmpty);
      for (final event in changes) {
        expect(event.file, 'coin_rates_cubit.dart', reason: '$event');
        expect(event.function, startsWith('CoinRatesCubit.'), reason: '$event');
        expect(event.function, isNot(contains('onChange')), reason: '$event');
        expect(_sourceOf(event), contains('emit('), reason: '$event');
      }
      // Different states come from different places.
      final loading = startingWith('State changed to CoinRatesLoading');
      final loaded = startingWith('State changed to CoinRatesLoaded');
      expect(loading.first.line, isNot(loaded.first.line));
    });

    testWidgets('of a state restored from saved prices is the function that '
        'shows them', (tester) async {
      writeStore({
        'selected_currency': 'SGD',
        'rates': {
          'SGD': {
            'loaded_at': '2026-12-27T03:00:00.000Z',
            'prices': {'BTC': 41000.5, 'ETH': 1300.5, 'LTC': 33.5},
          },
        },
      });
      offline = true;

      await openApp(tester);

      final changes = startingWith('State changed to ');
      expect(functionsOf(changes), contains('CoinRatesCubit._showSaved'));
      for (final event in changes) {
        expect(_sourceOf(event), contains('emit('), reason: '$event');
      }
    });

    testWidgets(
      'of the DEBUG lines of a request is the function that sends it',
      (tester) async {
        seedLevels(debug, off);

        await openApp(tester);

        final found = [
          ...startingWith('GET '),
          ...startingWith('Response status '),
        ];
        expect(found, hasLength(2), reason: logText());
        for (final event in found) {
          expect(event.file, 'coin_rate_remote_data_source.dart');
          expect(event.function, 'CoinRateRemoteDataSourceImpl.getCoinRates');
          expect(_sourceOf(event), matches(RegExp(r'[lL]og\w*\(')));
        }
      },
    );

    testWidgets('of reading and saving local_store.json is the function that '
        'reads or saves, also before the log has started', (tester) async {
      seedLevels(debug, off);
      await openApp(tester);

      await pickCurrency(tester, 'SGD');
      await pumpAll(tester);

      final reads = startingWith('Read local_store.json');
      final saves = startingWith('Saved local_store.json');
      expect(reads, isNotEmpty);
      expect(saves, isNotEmpty);
      expect(functionsOf(reads), contains('LocalStore.read'));
      expect({
        'LocalStore.read',
        'LocalStore._readForSave',
      }, containsAll(functionsOf(reads)));
      expect(functionsOf(saves), {'LocalStore.update'});
      for (final event in [...reads, ...saves]) {
        expect(event.file, 'local_store.dart', reason: '$event');
        expect(
          _sourceOf(event),
          matches(RegExp(r'[lL]og\w*\(')),
          reason: '$event',
        );
      }
    });

    testWidgets('of a warning about a broken local_store.json is the function '
        'that read it', (tester) async {
      disk.file(storeFile)
        ..createSync(recursive: true)
        ..writeAsStringSync('garbage');

      await openApp(tester);

      final found = startingWith('Could not read local_store.json');
      expect(functionsOf(found), {
        'LocalStore.read',
        'LocalStore._readForSave',
      }, reason: logText());
      for (final event in found) {
        expect(event.level, 'WARNING');
        expect(event.file, 'local_store.dart');
        expect(_sourceOf(event), contains('_warn('));
      }
    });

    testWidgets('of a warning about a save that fails is the function that '
        'saves', (tester) async {
      faulty = FaultyFileSystem(disk, folder: storeFile)
        ..fault = DiskFault.writeFails;

      await openApp(tester);

      final found = startingWith('Could not save local_store.json');
      expect(found, isNotEmpty, reason: logText());
      expect(functionsOf(found), {'LocalStore.update'});
      for (final event in found) {
        expect(event.level, 'WARNING');
        expect(event.file, 'local_store.dart');
        expect(_sourceOf(event), contains('_warn('));
      }
    });

    testWidgets('of the warning written before the log starts, when the disk '
        'hangs, is createApp', (tester) async {
      seedLevels(debug, debug);
      faulty = FaultyFileSystem(disk, folder: storeFile)
        ..fault = DiskFault.hangs;

      MyApp? app;
      unawaited(createApp().then((value) => app = value));
      await tester.pump(const Duration(seconds: 5));
      await pumpAll(tester);
      expect(app, isNotNull, reason: 'the app did not open');

      final event = startingWith('Could not read local_store.json').single;
      expect(event.file, 'main.dart', reason: '$event');
      expect(event.function, 'createApp', reason: '$event');
      expect(_sourceOf(event), contains('log('), reason: '$event');

      faulty.fault = DiskFault.none;
      faulty.releaseHung();
      await pumpAll(tester);
    });

    testWidgets('is on the line of a level change, also the last one before '
        'Off, and not on the first line of a file created later', (
      tester,
    ) async {
      seedLevels(off, off);
      await openApp(tester);

      sl<AppLogger>().setFileLevel(LogThreshold.error);
      sl<AppLogger>().setFileLevel(off);
      await pumpAll(tester);

      final found = events();
      expect(found, hasLength(3), reason: logText());
      expect(found.first.message, 'App $appVersion started');
      expect(found.first.file, isNull);
      expect(found.first.message, isNot(startsWith('[')));
      for (final event in found.skip(1)) {
        expect(event.message, startsWith('Log level changed from '));
        expect(event.file, isNotNull, reason: '$event');
        expect(event.function, isNotNull, reason: '$event');
      }
    });

    testWidgets('is not on the line that says which file is continued', (
      tester,
    ) async {
      await openApp(tester);
      final first = fileNames().single;

      clock = DateTime(2026, 12, 29, 0, 0, 5);
      await tapRefresh(tester);

      expect(fileNames(), hasLength(2));
      final next = _parse(linesOf(fileNames().last));
      expect(next.first.file, isNull, reason: logText());
      expect(next.first.message, startsWith('App $appVersion'));
      expect(next.first.message, contains(first));
      expect(next.length, greaterThan(1));
      expectAllLocated();
    });

    testWidgets('is written by a release build too, which prints nothing and '
        'puts no colour in the file', (tester) async {
      seedLevels(debug, debug);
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
      expect(events().length, greaterThan(5));
      expectAllLocated();
      expect(logText(), isNot(contains('\x1B')));
    });
  });

  group('F17 the location for each shape of code', () {
    final shapes =
        <
          ({
            String name,
            FutureOr<void> Function(AppLogger logger) write,
            String marker,
            String function,
          })
        >[
          (
            name: 'a top-level function',
            write: probeTopLevel,
            marker: 'top',
            function: 'probeTopLevel',
          ),
          (
            name: 'a method',
            write: LogProbe().method,
            marker: 'method',
            function: 'LogProbe.method',
          ),
          (
            name: 'a closure in a function',
            write: probeInClosure,
            marker: 'closure',
            function: 'probeInClosure',
          ),
          (
            name: 'a closure in a method',
            write: LogProbe().methodClosure,
            marker: 'mclosure',
            function: 'LogProbe.methodClosure',
          ),
          (
            name: 'a method after an await',
            write: LogProbe().afterAwait,
            marker: 'await',
            function: 'LogProbe.afterAwait',
          ),
          (
            name: 'a function that only writes for its caller',
            write: LogProbe().relaying,
            marker: 'relay',
            function: 'LogProbe.relaying',
          ),
        ];

    for (final shape in shapes) {
      testWidgets('names ${shape.name}, kept from before the log started', (
        tester,
      ) async {
        final fileSystem = memoryDisk();
        final printed = <String>[];
        final logger = buildLogger(
          fileSystem,
          TestClock(),
          console: printed.add,
        );

        await shape.write(logger);
        logger.start();
        await shape.write(logger);
        await settle(tester);

        final found = _parse(
          logLines(fileSystem, logNames(fileSystem).single),
        ).skip(1).toList();
        expect(found, hasLength(2));
        for (final event in found) {
          expect(event.file, _thisName, reason: '$event');
          expect(event.function, shape.function, reason: '$event');
          expect(event.line, _probeLine(shape.marker), reason: '$event');
        }
        expect(printed, hasLength(3));
      });
    }

    testWidgets('keeps a file full of located lines within 10 MB, with no '
        'event lost or cut', (tester) async {
      final fileSystem = memoryDisk();
      final logger = buildLogger(fileSystem, TestClock())..start();
      probeTopLevel(logger, 'x');
      await settle(tester);
      final first = logNames(fileSystem).single;
      final size = logSize(fileSystem, first);
      final oneLine = utf8
          .encode('${logLines(fileSystem, first).last}\n')
          .length;

      // One byte more than what is left, location included.
      final message = 'y' * (tenMb - size + 1 - (oneLine - 1));
      probeTopLevel(logger, message);
      await settle(tester);

      expect(logNames(fileSystem), hasLength(2));
      for (final name in logNames(fileSystem)) {
        expect(logSize(fileSystem, name), lessThanOrEqualTo(tenMb));
      }
      final next = logNames(fileSystem).firstWhere((name) => name != first);
      expect(logLines(fileSystem, next).last, endsWith(' $message'));
    });
  });

  group('F17 the location of an error nobody caught', () {
    const framework =
        '#0      State.setState '
        '(package:flutter/src/widgets/framework.dart:1199:9)';
    const zone = '#0      _rootRun (dart:async/zone.dart:1399:47)';

    final traces =
        <({String name, String? stack, String? location, String? firstBelow})>[
          (
            name: 'is the first line of the app in the stack trace',
            stack:
                '$framework\n'
                '#1      PriceScreen.pick '
                '(package:bitcoin_ticker/a/price_screen.dart:41:7)\n'
                '#2      CoinRatesCubit.fetchRates '
                '(package:bitcoin_ticker/a/coin_rates_cubit.dart:77:5)',
            location: 'price_screen.dart:41 PriceScreen.pick',
            firstBelow: framework,
          ),
          (
            name: 'is the function around a closure',
            stack:
                '$framework\n'
                '#1      PriceScreen.build.<anonymous closure>'
                '.<anonymous closure> '
                '(package:bitcoin_ticker/a/price_screen.dart:52:3)',
            location: 'price_screen.dart:52 PriceScreen.build',
            firstBelow: framework,
          ),
          (
            name: 'counts a file of the run as code of the app',
            stack:
                '$framework\n'
                '#1      pokeIt (file:///C:/work/test/poke_test.dart:9:3)',
            location: 'poke_test.dart:9 pokeIt',
            firstBelow: framework,
          ),
          (
            name: 'is the first line when none is of the app',
            stack: '$zone\n$framework',
            location: 'zone.dart:1399 _rootRun',
            firstBelow: zone,
          ),
          (
            name: 'is left out when there is no stack trace',
            stack: null,
            location: null,
            firstBelow: null,
          ),
          (
            name: 'is left out when the stack trace is empty',
            stack: '',
            location: null,
            firstBelow: null,
          ),
          (
            name: 'is left out when the stack trace has no frame to read',
            stack: 'probe: not a stack trace',
            location: null,
            firstBelow: null,
          ),
        ];

    /// Opens the app, hooks the handlers as `main()` does, and lets [raise]
    /// call one of them.
    Future<void> raiseInApp(WidgetTester tester, void Function() raise) async {
      await openApp(tester);
      console.clear();
      final onFlutterError = FlutterError.onError;
      final onPlatformError = PlatformDispatcher.instance.onError;
      FlutterError.onError = (_) {};
      PlatformDispatcher.instance.onError = (_, _) => true;
      try {
        logUncaughtErrors(sl<AppLogger>());
        raise();
      } finally {
        FlutterError.onError = onFlutterError;
        PlatformDispatcher.instance.onError = onPlatformError;
      }
      await pumpAll(tester);
    }

    void expectLocation(String? location) {
      final event = startingWith('Uncaught error: ').single;
      expect(event.level, 'ERROR');
      final got = event.file == null
          ? null
          : '${event.file}:${event.line} ${event.function}';
      expect(got, location, reason: logText());
      expect(
        event.message,
        startsWith('Uncaught error: ProbeError: probe went wrong'),
      );
      // Flutter prints it itself (F16); the log adds no copy to the console.
      expect(console, isEmpty);
    }

    for (final trace in traces) {
      testWidgets('thrown while building ${trace.name}', (tester) async {
        final stack = trace.stack;

        await raiseInApp(tester, () {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: ProbeError(),
              stack: stack == null ? null : StackTrace.fromString(stack),
            ),
          );
        });

        expectLocation(trace.location);
        final below = trace.firstBelow;
        if (below != null) {
          final event = startingWith('Uncaught error: ').single;
          expect(allLines()[event.at + 1], below);
        }
      });

      // The engine always hands over a stack trace.
      if (trace.stack case final stack?) {
        testWidgets('thrown asynchronously ${trace.name}', (tester) async {
          await raiseInApp(tester, () {
            PlatformDispatcher.instance.onError!(
              ProbeError(),
              StackTrace.fromString(stack),
            );
          });

          expectLocation(trace.location);
        });
      }
    }

    testWidgets('that was really thrown is where it was thrown', (
      tester,
    ) async {
      await raiseInApp(tester, () {
        try {
          probeThrow();
        } on ProbeError catch (e, stackTrace) {
          PlatformDispatcher.instance.onError!(e, stackTrace);
        }
      });

      expectLocation('$_thisName:${_probeLine('throw')} probeThrow');
    });
  });

  group('F17 the colours of the console', () {
    const colours = {'DEBUG': 90, 'INFO': 32, 'WARNING': 33, 'ERROR': 31};

    /// Each event is wholly in the colour of its level, line by line, and
    /// ends with the colour taken off.
    void expectColoured() {
      expect(console, isNotEmpty);
      for (final event in console) {
        final level = _parse([
          withoutColor(event).split('\n').first,
        ]).single.level;
        final open = '\x1B[${colours[level]}m';
        for (final line in event.split('\n')) {
          expect(line, startsWith(open), reason: jsonEncode(event));
          expect(line, endsWith('\x1B[0m'), reason: jsonEncode(event));
          expect(
            line.substring(open.length, line.length - '\x1B[0m'.length),
            isNot(contains('\x1B')),
            reason: jsonEncode(event),
          );
        }
      }
    }

    testWidgets('follow the level, over the whole event and its stack trace', (
      tester,
    ) async {
      seedLevels(debug, debug);

      await openApp(tester);
      await failTwice(tester);

      expectColoured();
      final levels = {
        for (final event in console)
          _parse([withoutColor(event).split('\n').first]).single.level,
      };
      expect(levels, colours.keys.toSet());
      // Both failures carry a stack trace, so the loop above saw its lines.
      expect(
        console.where((event) => event.contains('\n')),
        hasLength(greaterThanOrEqualTo(2)),
      );
      final started = console.singleWhere(
        (event) => event.contains('App $appVersion started'),
      );
      expect(started, startsWith('\x1B[32m'));
    });

    testWidgets('are the only difference between the console and the file', (
      tester,
    ) async {
      seedLevels(debug, debug);

      await openApp(tester);
      await failTwice(tester);

      expect(
        console.map((event) => '${withoutColor(event)}\n').join(),
        logText(),
      );
      expect(logText(), isNot(contains('\x1B')));
      expect(logText(), isNot(contains('[0m')));
    });

    testWidgets('and the locations are there when the log file cannot be '
        'written', (tester) async {
      faulty.fault = DiskFault.writeFails;

      await openApp(tester);
      await failTwice(tester);

      expectColoured();
      final found = _parse([
        for (final event in console) ...withoutColor(event).split('\n'),
      ]);
      expect(found.length, greaterThan(5));
      for (final event in found) {
        expect(
          event.file == null,
          event.message.startsWith('App '),
          reason: '$event',
        );
      }
    });
  });
}
