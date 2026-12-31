import 'dart:async';
import 'dart:io' show Platform;
import 'dart:io' as io;

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' show Right;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/currency_panel.dart';
import 'helpers/faulty_file_system.dart';
import 'helpers/log_disk.dart';
import 'helpers/settings_panel.dart';
import 'helpers/title_bar.dart';
import 'helpers/windows_theme.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

/// A disk that answers two reads of the settings file and hangs from the third
/// on. `LocalStore` asks for its file once a read.
class HangsFromThirdRead extends FaultyFileSystem {
  HangsFromThirdRead(super.delegate, {required super.folder});

  int reads = 0;

  @override
  File file(dynamic path) {
    if (path == folder && ++reads == 3) fault = DiskFault.hangs;
    return super.file(path);
  }
}

void main() {
  // `main()` cannot run in a test: both error handlers are global and it opens
  // the real disk. So its source is read, as windows_runner_test.dart does.
  test('main prints to the console in a debug run only', () {
    final source = io.File('lib/main.dart').readAsStringSync();
    final main = source.substring(
      source.indexOf('Future<void> main()'),
      source.indexOf('runApp('),
    );

    expect(
      main,
      contains(
        'await init(console: kDebugMode ? debugPrintSynchronously : null);',
      ),
    );
    expect(
      main,
      contains(
        'logUncaughtErrors(sl<AppLogger>(), printsToConsole: kDebugMode);',
      ),
    );
    expect('kDebugMode'.allMatches(source), hasLength(2));
  });

  group('F16 createApp', () {
    late MemoryFileSystem disk;

    final root = Platform.environment['LOCALAPPDATA']!;

    Future<void> build(FileSystem fileSystem) async {
      await init();
      await sl.unregister<FileSystem>();
      sl.registerLazySingleton<FileSystem>(() => fileSystem);
    }

    String log() => [
      for (final file
          in disk
              .directory(disk.path.join(root, 'bitcoin_ticker', 'logs'))
              .listSync()
              .whereType<File>())
        withoutLocation(file.readAsStringSync()),
    ].join();

    setUp(() => disk = MemoryFileSystem(style: FileSystemStyle.windows));
    tearDown(() => sl.reset());

    testWidgets(
      'starts the log and rethrows when reading the settings throws',
      (tester) async {
        await build(disk);
        final repository = MockSettingsRepository();
        final error = StateError('broken settings');
        when(repository.getLogLevels).thenAnswer((_) async => throw error);
        when(
          repository.getSelectedCurrency,
        ).thenAnswer((_) async => const Right(null));
        when(
          repository.getThemeChoice,
        ).thenAnswer((_) async => const Right(null));
        await sl.unregister<SettingsRepository>();
        sl.registerLazySingleton<SettingsRepository>(() => repository);
        Object? thrown;

        unawaited(
          createApp().then<void>((_) {}, onError: (Object e) => thrown = e),
        );
        await settle(tester);

        expect(thrown, same(error));
        sl<AppLogger>().logUncaught(error, null);
        await settle(tester);
        expect(log(), contains('INFO App $appVersion started'));
        expect(log(), contains('ERROR Uncaught error: StateError'));
      },
    );

    testWidgets('opens with the defaults after 5 seconds when the store hangs, '
        'keeps the saved choice, and logs it once', (tester) async {
      final storePath = disk.path.join(
        root,
        'bitcoin_ticker',
        'local_store.json',
      );
      const saved =
          '{"selected_currency":"GBP","log_level":"debug","theme":"dark"}';
      disk.file(storePath)
        ..createSync(recursive: true)
        ..writeAsStringSync(saved);
      final faulty = FaultyFileSystem(disk, folder: storePath)
        ..fault = DiskFault.hangs;
      await build(faulty);
      MyApp? app;

      unawaited(createApp().then((value) => app = value));
      await tester.pump(const Duration(milliseconds: 4900));
      expect(app, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      await settle(tester);

      expect(app?.startCurrency, defaultCurrency);
      expect(app?.startTheme, ThemeChoice.system);
      expect(disk.file(storePath).readAsStringSync(), saved);
      expect(
        'WARNING Could not read local_store.json: TimeoutException'.allMatches(
          log(),
        ),
        hasLength(1),
      );
      faulty
        ..fault = DiskFault.none
        ..releaseHung();
      await settle(tester);
    });

    testWidgets('opens with the defaults after 5 seconds when the store hangs '
        'from the third read of a setting', (tester) async {
      final storePath = disk.path.join(
        root,
        'bitcoin_ticker',
        'local_store.json',
      );
      const saved = '{"selected_currency":"GBP","theme":"dark"}';
      disk.file(storePath)
        ..createSync(recursive: true)
        ..writeAsStringSync(saved);
      final faulty = HangsFromThirdRead(disk, folder: storePath);
      await build(faulty);
      MyApp? app;

      unawaited(createApp().then((value) => app = value));
      await tester.pump(const Duration(milliseconds: 4900));
      // The third read began, so the first two were answered.
      expect(faulty.reads, 3);
      expect(app, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      await settle(tester);

      expect(app, isNotNull, reason: 'the window never came');
      expect(app!.startCurrency, defaultCurrency);
      expect(app!.startTheme, ThemeChoice.system);
      expect(disk.file(storePath).readAsStringSync(), saved);
      expect(
        'WARNING Could not read local_store.json: TimeoutException'.allMatches(
          log(),
        ),
        hasLength(1),
      );
      faulty
        ..fault = DiskFault.none
        ..releaseHung();
      await settle(tester);
    });
  });

  group('F14 theme', f14Theme);

  testWidgets('F16 Ctrl+Shift+L without a console leaves no trace in the log', (
    tester,
  ) async {
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    var now = DateTime(2026, 12, 29, 10);
    await init();
    await sl.unregister<FileSystem>();
    await sl.unregister<Clock>();
    await sl.unregister<http.Client>();
    sl
      ..registerLazySingleton<FileSystem>(() => disk)
      ..registerLazySingleton<Clock>(
        () =>
            () => now,
      )
      ..registerLazySingleton<http.Client>(
        () => MockClient((_) async => http.Response('', 500)),
      );
    addTearDown(sl.reset);
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    await tester.pumpWidget(app!);
    await settle(tester);

    await pressConsoleShortcut(tester);
    await settle(tester);
    // A new day: the next lines go to a new file, which changes what the log
    // says about its writing.
    now = now.add(const Duration(days: 1));
    await tester.tap(find.widgetWithIcon(IconButton, Icons.refresh));
    await settle(tester);
    await settle(tester);

    final files = disk
        .directory(
          disk.path.join(
            Platform.environment['LOCALAPPDATA']!,
            'bitcoin_ticker',
            'logs',
          ),
        )
        .listSync()
        .whereType<File>()
        .toList();
    final log = [for (final file in files) file.readAsStringSync()].join();
    expect(files, hasLength(2));
    expect(log, contains('State changed to CoinRatesError'));
    expect(log, isNot(contains('State changed to SettingsState')));
  });

  test('main sends uncaught errors to the log before the app runs', () {
    final source = io.File('lib/main.dart').readAsStringSync();
    int at(String statement) {
      final match = RegExp(
        '^  ${RegExp.escape(statement)}',
        multiLine: true,
      ).firstMatch(source);
      expect(match, isNotNull, reason: 'main() has no `$statement`');
      return match!.start;
    }

    final init = at('await init(');
    final logging = at('logUncaughtErrors(');
    final run = at('runApp(');

    expect(logging, inExclusiveRange(init, run));
  });
}

/// The app as `createApp()` builds it, on a fake disk.
void f14Theme() {
  late MemoryFileSystem disk;
  late bool offline;
  late int requests;

  final root = Platform.environment['LOCALAPPDATA']!;
  String inApp(String name) => disk.path.join(root, 'bitcoin_ticker', name);

  setUp(() {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    offline = false;
    requests = 0;
  });
  tearDown(() => sl.reset());

  void save(String json) => disk.file(inApp('local_store.json'))
    ..createSync(recursive: true)
    ..writeAsStringSync(json);

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 720),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await init();
    await sl.unregister<FileSystem>();
    await sl.unregister<http.Client>();
    sl
      ..registerLazySingleton<FileSystem>(() => disk)
      ..registerLazySingleton<http.Client>(
        () => MockClient((_) async {
          requests++;
          if (offline) throw http.ClientException('Failed host lookup');
          return http.Response(
            '{"bitcoin":{"usd":100},"ethereum":{"usd":10},'
            '"litecoin":{"usd":1}}',
            200,
          );
        }),
      );
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    await tester.pumpWidget(app!);
  }

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(PriceScreen))).brightness;

  for (final (choice, windows, expected) in const [
    (ThemeChoice.system, Brightness.light, Brightness.light),
    (ThemeChoice.system, Brightness.dark, Brightness.dark),
    (ThemeChoice.light, Brightness.light, Brightness.light),
    (ThemeChoice.light, Brightness.dark, Brightness.light),
    (ThemeChoice.dark, Brightness.light, Brightness.dark),
    (ThemeChoice.dark, Brightness.dark, Brightness.dark),
  ]) {
    testWidgets('opens on the saved theme from the first frame: '
        '${choice.name} with Windows ${windows.name}', (tester) async {
      setWindowsTheme(tester, windows);
      save('{"theme":"${choice.name}"}');

      await open(tester);

      expect(shown(tester), expected);
      await settle(tester);
      expect(shown(tester), expected);
    });
  }

  for (final (what, saved) in const [
    ('no file', null),
    ('an unknown value', '{"theme":"blue"}'),
  ]) {
    testWidgets('opens on the saved theme from the first frame: System with '
        '$what', (tester) async {
      for (final windows in Brightness.values) {
        setWindowsTheme(tester, windows);
        if (saved != null) save(saved);
        await tester.pumpWidget(const SizedBox());
        await sl.reset();

        await open(tester);

        expect(shown(tester), windows);
        await settle(tester);
      }
    });
  }

  Future<ByteData> pixels(WidgetTester tester) async {
    final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
    final data = await tester.runAsync(() async {
      final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
      final bytes = await image.toByteData();
      image.dispose();
      return bytes;
    });
    return data!;
  }

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  for (final (scene, reach) in <(String, Future<void> Function(WidgetTester))>[
    ('the panel open', (t) async => openSettings(t)),
    (
      'an error behind the panel',
      (t) async {
        offline = true;
        await t.tap(find.widgetWithIcon(IconButton, Icons.refresh));
        await settle(t);
        await openSettings(t);
      },
    ),
    (
      'the currency panel open',
      (t) async {
        await t.tap(currencyButton);
        await t.pump();
      },
    ),
  ]) {
    testWidgets('changes every pixel in one frame, with $scene', (
      tester,
    ) async {
      setWindowsTheme(tester, Brightness.dark);
      await open(tester);
      await wait(tester);
      await reach(tester);
      await wait(tester);
      final dark = await pixels(tester);

      setWindowsTheme(tester, Brightness.light);
      await tester.pump();
      final first = await pixels(tester);
      await wait(tester);
      final later = await pixels(tester);

      List<int> bytes(ByteData data) => data.buffer.asUint8List();
      expect(listEquals(bytes(first), bytes(dark)), isFalse);
      expect(listEquals(bytes(first), bytes(later)), isTrue);
    });
  }

  testWidgets('keeps the screen, its cubit, the open panel, the focus and the '
      'scroll position', (tester) async {
    setWindowsTheme(tester, Brightness.dark);
    await open(tester, size: const Size(350, 360));
    await wait(tester);
    await openSettings(tester);
    await tabTo(tester, themeSegment('System'));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await wait(tester);
    final screen = tester.state(find.byType(PriceScreen));
    final cubit = tester
        .element(find.byType(PriceScreen))
        .read<CoinRatesCubit>();
    final panel = tester.state(settingsPanel);
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: settingsPanel, matching: find.byType(Scrollable)),
        )
        .position;
    position.jumpTo(10);
    await tester.pump();
    final sent = requests;

    for (final change in <Future<void> Function()>[
      () async => tester.sendKeyEvent(LogicalKeyboardKey.enter),
      () async => pickTheme(tester, 'System'),
      () async => setWindowsTheme(tester, Brightness.light),
    ]) {
      final focused = FocusManager.instance.primaryFocus;
      await change();
      await tester.pump();

      expect(tester.state(find.byType(PriceScreen)), same(screen));
      expect(
        tester.element(find.byType(PriceScreen)).read<CoinRatesCubit>(),
        same(cubit),
      );
      expect(tester.state(settingsPanel), same(panel));
      expect(FocusManager.instance.primaryFocus, same(focused));
      expect(position.pixels, 10);
    }
    expect(requests, sent);
  });

  testWidgets('follows Windows only on System', (tester) async {
    setWindowsTheme(tester, Brightness.light);
    await open(tester);
    await wait(tester);
    await openSettings(tester);

    Future<List<Brightness>> switching() async {
      final seen = <Brightness>[];
      for (final windows in const [Brightness.dark, Brightness.light]) {
        setWindowsTheme(tester, windows);
        await tester.pump();
        seen.add(shown(tester));
      }
      return seen;
    }

    expect(await switching(), [Brightness.dark, Brightness.light]);
    await pickTheme(tester, 'Light');
    expect(await switching(), [Brightness.light, Brightness.light]);
    await pickTheme(tester, 'Dark');
    expect(await switching(), [Brightness.dark, Brightness.dark]);
    await pickTheme(tester, 'System');
    expect(await switching(), [Brightness.dark, Brightness.light]);
  });

  for (final choice in ThemeChoice.values) {
    for (final windows in Brightness.values) {
      testWidgets('opens with the title bar of the theme on screen: '
          '${choice.name} with Windows ${windows.name}', (tester) async {
        setWindowsTheme(tester, windows);
        save('{"theme":"${choice.name}"}');
        final titleBar = recordTitleBar(tester);

        await open(tester);
        await wait(tester);

        expect(titleBar, [shown(tester) == Brightness.dark]);
      });
    }
  }

  testWidgets('keeps the title bar when Windows changes under Light or Dark, '
      'follows it on System', (tester) async {
    setWindowsTheme(tester, Brightness.light);
    final titleBar = recordTitleBar(tester);
    await open(tester);
    await wait(tester);
    await openSettings(tester);

    Future<List<bool>> switching() async {
      titleBar.clear();
      for (final windows in const [Brightness.dark, Brightness.light]) {
        setWindowsTheme(tester, windows);
        await tester.pump();
      }
      return [...titleBar];
    }

    expect(await switching(), [true, false]);
    await pickTheme(tester, 'Light');
    expect(await switching(), isEmpty);
    titleBar.clear();
    await pickTheme(tester, 'Dark');
    expect(titleBar, [true]);
    expect(await switching(), isEmpty);
    titleBar.clear();
    await pickTheme(tester, 'System');
    expect(titleBar, [false]);
    expect(await switching(), [true, false]);
  });

  testWidgets('opening the app writes no line about the theme', (tester) async {
    save('{"theme":"dark"}');

    await open(tester);
    await wait(tester);
    setWindowsTheme(tester, Brightness.dark);
    await wait(tester);

    final log = [
      for (final file
          in disk.directory(inApp('logs')).listSync().whereType<File>())
        file.readAsStringSync(),
    ].join();
    expect(log, contains('State changed to CoinRatesLoaded'));
    expect(log, isNot(contains('ThemeChoice')));
  });
}
