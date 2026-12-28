import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/logging/uncaught_errors.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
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
import '../helpers/log_disk.dart' show withoutLocation;
import '../helpers/price_card.dart';

class ProbeError {
  @override
  String toString() => 'first half of the message\nsecond half of the message';
}

/// F15 through the real app: DI graph from `init()`, only `http.Client`,
/// `FileSystem` and `Clock` are replaced.
void main() {
  final localAppData = io.Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final folder = '$appFolder\\logs';
  const first = '2026-12-28_140532.log';
  final stack = StackTrace.fromString(
    '#0      probeOne (package:probe/probe.dart:1:2)\n'
    '#1      probeTwo (package:probe/probe.dart:3:4)',
  );

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late List<String> sent;
  late DateTime clock;
  late bool offline;

  Future<void> bootApp() async {
    await init();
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
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        sent.add(currency);
        if (offline) throw http.ClientException('Failed host lookup');
        return currency == 'usd'
            ? http.Response(fixture('coin_rates_usd.json'), 200)
            : http.Response(
                '{"bitcoin":{"sgd":43210.75},"ethereum":{"sgd":1350.5},'
                '"litecoin":{"sgd":36.25}}',
                200,
              );
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    faulty = FaultyFileSystem(disk, folder: folder);
    sent = [];
    offline = false;
    clock = DateTime(2026, 12, 28, 14, 5, 32, 123);
    await bootApp();
  });

  tearDown(() => sl.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// Opens the app. It must not wait for the log.
  Future<void> openApp(WidgetTester tester) async {
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    expect(app, isNotNull, reason: 'the app did not open');
    await tester.pumpWidget(app!);
    await settle(tester);
  }

  /// Runs [body] with uncaught errors going to the log, as `main()` sets up,
  /// and puts the handlers back before the test ends.
  Future<void> loggingUncaughtErrors(Future<void> Function() body) async {
    final onFlutterError = FlutterError.onError;
    final onPlatformError = PlatformDispatcher.instance.onError;
    logUncaughtErrors(sl<AppLogger>());
    try {
      await body();
    } finally {
      FlutterError.onError = onFlutterError;
      PlatformDispatcher.instance.onError = onPlatformError;
    }
  }

  List<String> names() {
    final directory = disk.directory(folder);
    if (!directory.existsSync()) return [];
    return [
      for (final entity in directory.listSync())
        if (entity is File) entity.basename,
    ]..sort();
  }

  /// Without the location of each event (F17).
  List<String> lines([String name = first]) => const LineSplitter().convert(
    withoutLocation(disk.file('$folder\\$name').readAsStringSync()),
  );

  List<String> allLines() => [for (final name in names()) ...lines(name)];

  /// The index of the single `ERROR` line of an uncaught error of [type].
  int uncaughtLine(List<String> log, String type) {
    final pattern = RegExp(
      r'^2026-12-28 14:05:32\.123 [+-]\d{2}:\d{2} ERROR +Uncaught error: '
      '$type: ',
    );
    final found = log.where(pattern.hasMatch).toList();
    expect(found, hasLength(1), reason: log.join('\n'));
    return log.indexOf(found.single);
  }

  void expectUsdPrices() {
    expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
    expect(priceCard('ETH', '1,466.00', 'USD'), findsOneWidget);
    expect(priceCard('LTC', '39.36', 'USD'), findsOneWidget);
  }

  group('F15 the log of the running app', () {
    testWidgets('has a file in %LOCALAPPDATA% whose first line is the app '
        'version, and shows nothing about it', (tester) async {
      await openApp(tester);

      expectUsdPrices();
      expect(names(), [first]);
      expect(
        lines().first,
        matches(
          r'^2026-12-28 14:05:32\.123 [+-]\d{2}:\d{2} INFO +App '
          '${RegExp.escape(appVersion)} started\$',
        ),
      );
      expect(
        find.textContaining(RegExp(r'\blogs?\b', caseSensitive: false)),
        findsNothing,
      );
    });

    testWidgets('gets a new file when the app is opened again', (tester) async {
      await openApp(tester);
      await tester.pumpWidget(const SizedBox());
      await sl.reset();
      clock = DateTime(2026, 12, 28, 15);
      await bootApp();

      await openApp(tester);

      expect(names(), [first, '2026-12-28_150000.log']);
    });

    // The whole value of the field, build number and all.
    test('the app version is the one in pubspec.yaml', () {
      final version = RegExp(
        r'^version:\s*(\S+)',
        multiLine: true,
      ).firstMatch(io.File('pubspec.yaml').readAsStringSync())!.group(1);

      expect(appVersion, version);
    });
  });

  group('F15 uncaught errors', () {
    testWidgets(
      'logs an error thrown while building the screen, with its stack '
      'trace, and still hands it to Flutter',
      (tester) async {
        await loggingUncaughtErrors(() async {
          await openApp(tester);

          await tester.pumpWidget(
            Builder(builder: (_) => throw StateError('broke in build')),
          );
          expect(tester.takeException(), isStateError);
          await settle(tester);
        });

        final log = lines();
        final at = uncaughtLine(log, 'StateError');
        expect(log[at], contains('broke in build'));
        expect(log[at + 1], contains('#0'));
      },
    );

    testWidgets('logs an error reported by the framework', (tester) async {
      await loggingUncaughtErrors(() async {
        await openApp(tester);

        FlutterError.reportError(
          FlutterErrorDetails(exception: ProbeError(), stack: stack),
        );
        expect(tester.takeException(), isA<ProbeError>());
        await settle(tester);
      });

      final log = lines();
      final at = uncaughtLine(log, 'ProbeError');
      expect(log[at], contains('first half of the message'));
      expect(log[at], contains('second half of the message'));
      expect(log[at + 1], contains('probeOne'));
      expect(log[at + 2], contains('probeTwo'));
    });

    testWidgets('logs an asynchronous error nobody caught, and still lets it '
        'reach the console', (tester) async {
      final printed = <String>[];
      var handled = true;

      await loggingUncaughtErrors(() async {
        await openApp(tester);

        final print = debugPrint;
        debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
        try {
          handled = PlatformDispatcher.instance.onError!(ProbeError(), stack);
          await settle(tester);
        } finally {
          debugPrint = print;
        }
      });

      final log = lines();
      final at = uncaughtLine(log, 'ProbeError');
      expect(log[at], contains('second half of the message'));
      expect(log[at + 1], contains('probeOne'));
      // `false` leaves the printing to Flutter, as before.
      expect(
        !handled || printed.any((line) => line.contains('first half')),
        isTrue,
      );
    });

    testWidgets('writes the path of %LOCALAPPDATA% as its name', (
      tester,
    ) async {
      await loggingUncaughtErrors(() async {
        await openApp(tester);

        PlatformDispatcher.instance.onError!(
          FileSystemException('denied', '$appFolder\\local_store.json'),
          StackTrace.fromString('#0      f ($localAppData\\x.dart:1:1)'),
        );
        await settle(tester);
      });

      final content = lines().join('\n');
      expect(content, isNot(contains(localAppData)));
      expect(
        content,
        contains(r'%LOCALAPPDATA%\bitcoin_ticker\local_store.json'),
      );
      expect(content, contains(r'%LOCALAPPDATA%\x.dart'));
    });
  });

  group('F15 a log that does not work does not harm the app', () {
    /// Opens, picks a currency, refreshes and hits an uncaught error: all of
    /// it works as with a log, and nothing on screen tells about the log.
    Future<void> useApp(WidgetTester tester) async {
      await loggingUncaughtErrors(() async {
        await openApp(tester);
        expectUsdPrices();

        await pickCurrency(tester, 'SGD');
        await settle(tester);
        expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);

        await tester.tap(find.byTooltip('Refresh'));
        await settle(tester);
        expect(priceCard('BTC', '43,210.75', 'SGD'), findsOneWidget);

        FlutterError.reportError(
          FlutterErrorDetails(exception: ProbeError(), stack: stack),
        );
        // Only the error itself: the log adds none of its own.
        expect(tester.takeException(), isA<ProbeError>());
        await settle(tester);
      });

      expect(sent, ['usd', 'sgd', 'sgd']);
      expect(
        disk.file('$appFolder\\local_store.json').readAsStringSync(),
        contains('SGD'),
      );
      expect(find.byType(ErrorNotice), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.textContaining(RegExp(r'\blogs?\b', caseSensitive: false)),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    }

    for (final fault in [DiskFault.writeFails, DiskFault.writeStopsHalfway]) {
      testWidgets('when ${fault.name}', (tester) async {
        faulty.fault = fault;

        await useApp(tester);
      });
    }

    testWidgets('when writing hangs, and logs again once it works', (
      tester,
    ) async {
      faulty.fault = DiskFault.hangs;

      await useApp(tester);

      faulty.fault = DiskFault.none;
      // Past the time the logger waits for a write, so no timer is left.
      await tester.pump(const Duration(seconds: 31));
      await settle(tester);
      sl<AppLogger>().log(LogLevel.info, 'after recovery');
      await settle(tester);

      expect(
        allLines().where((line) => line.endsWith('after recovery')),
        hasLength(1),
      );
    });

    testWidgets('when a load fails and is tried again while nothing can be '
        'written', (tester) async {
      faulty.fault = DiskFault.writeFails;
      offline = true;

      await openApp(tester);

      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      offline = false;
      await tester.tap(find.text('Retry'));
      await settle(tester);

      expect(sent, ['usd', 'usd']);
      expectUsdPrices();
      expect(find.byType(ErrorNotice), findsNothing);
      expect(names(), isEmpty);
    });

    testWidgets('when old log files cannot be deleted', (tester) async {
      for (var day = 1; day <= 6; day++) {
        disk.file('$folder\\2026-01-0${day}_080000.log')
          ..createSync(recursive: true)
          ..writeAsStringSync('old');
      }
      faulty.fault = DiskFault.deleteFails;

      await useApp(tester);
    });

    testWidgets('when the log folder cannot be created', (tester) async {
      disk.file(folder).createSync(recursive: true);

      await useApp(tester);
    });

    testWidgets('when there is no LOCALAPPDATA for the log', (tester) async {
      await sl.unregister<AppLogger>();
      sl.registerLazySingleton<AppLogger>(
        () => AppLogger(
          fileSystem: faulty,
          folderPath: null,
          localAppDataPath: null,
          appVersion: appVersion,
          now: () => clock,
        ),
      );

      await useApp(tester);

      expect(names(), isEmpty);
    });
  });
}
