import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/price_card.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';
import '../helpers/title_bar.dart';
import '../helpers/windows_theme.dart';

/// The Windows title bar of F14, seen from the messages the app sends to its
/// window: real DI graph from `init()`, only `http.Client`, `FileSystem`,
/// `Clock` and the window are replaced. `true` asks for a dark bar. The colors
/// of the real window are manual cases (ST-F14-01 to 03).
void main() {
  final localAppData = Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';
  final logFolder = '$appFolder\\logs';

  const light = Brightness.light;
  const dark = Brightness.dark;
  const offlineMessage = 'No internet connection';
  const rateLimitMessage = 'Too many requests, try again in a minute';

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late bool offline;
  late int status;
  // While set, requests wait for it.
  Completer<void>? gate;
  late int requests;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => faulty);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => DateTime(2026, 12, 30, 10, 15),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        requests++;
        await gate?.future;
        if (offline) throw http.ClientException('Failed host lookup');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(
          '{"bitcoin":{"$currency":41000.5},'
          '"ethereum":{"$currency":1466},"litecoin":{"$currency":39.36}}',
          status,
        );
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    faulty = FaultyFileSystem(disk, folder: storeFile);
    offline = false;
    status = 200;
    gate = null;
    requests = 0;
    await bootApp();
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final notice = find.byType(ErrorNotice);
  final refresh = find.widgetWithIcon(IconButton, Icons.refresh);
  final label = find.textContaining('Prices from');
  final progress = find.byType(LinearProgressIndicator);

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// `createApp()`, waited for while the test clock runs.
  Future<MyApp> buildApp(WidgetTester tester) async {
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    expect(app, isNotNull, reason: 'the app did not open');
    return app!;
  }

  /// Opens the app in front of a window that records what it is told.
  /// `atFirstFrame` is what the window had heard when the first frame was
  /// drawn; `calls` keeps growing. Without [hasWindow] nothing is recorded and
  /// the test sets up the other end of the channel itself.
  Future<({List<bool> calls, List<bool> atFirstFrame})> openApp(
    WidgetTester tester, {
    bool refuses = false,
    bool hasWindow = true,
  }) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = hasWindow
        ? recordTitleBar(tester, refuses: refuses)
        : <bool>[];
    await tester.pumpWidget(await buildApp(tester));
    final atFirstFrame = List.of(calls);
    await settle(tester);
    return (calls: calls, atFirstFrame: atFirstFrame);
  }

  /// Closes the app and opens it again on the same disk.
  Future<({List<bool> calls, List<bool> atFirstFrame})> reopenApp(
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    await sl.reset();
    await bootApp();
    return openApp(tester);
  }

  Future<void> openPanel(WidgetTester tester) async {
    await openSettings(tester);
    await settle(tester);
    expect(settingsPanel, findsOneWidget);
  }

  /// Picks [name] and lets the one second of F14 pass.
  Future<void> pick(WidgetTester tester, String name) async {
    await pickTheme(tester, name);
    await tester.pump(const Duration(seconds: 1));
  }

  /// Windows switches its app mode while the app is open; one second passes.
  Future<void> switchWindows(WidgetTester tester, Brightness mode) async {
    setWindowsTheme(tester, mode);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await settle(tester);
  }

  void writeStore(String content) {
    disk.file(storeFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  void saveChoice(String choice) => writeStore(jsonEncode({'theme': choice}));

  String labelText(WidgetTester tester) {
    final text = tester.widget<Text>(label);
    return text.data ?? text.textSpan!.toPlainText();
  }

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(PriceScreen))).brightness;

  /// The app shows the [mode] version and the title bar was last told the
  /// same.
  void expectBoth(WidgetTester tester, List<bool> calls, Brightness mode) {
    expect(shown(tester), mode, reason: 'the colors of the app');
    expect(calls, isNotEmpty, reason: 'the title bar was never told anything');
    expect(calls.last, mode == dark, reason: 'the title bar, told: $calls');
  }

  /// The window heard the [mode] version by the first frame, and never the
  /// other one.
  void expectFromTheStart(
    WidgetTester tester,
    ({List<bool> calls, List<bool> atFirstFrame}) window,
    Brightness mode,
  ) {
    expect(window.atFirstFrame, isNotEmpty, reason: 'at the first frame');
    expect(window.atFirstFrame, everyElement(mode == dark));
    expect(window.calls, everyElement(mode == dark), reason: 'later');
    expectBoth(tester, window.calls, mode);
  }

  /// Every line of the log, which must exist.
  String log() {
    final text = [
      for (final file in disk.directory(logFolder).listSync())
        disk.file(file.path).readAsStringSync(),
    ].join();
    expect(text, contains('started'));
    return text;
  }

  /// Nothing went wrong that F15 wants written down, and no line at any level
  /// is about the title bar.
  void expectNothingLoggedAboutTheBar() {
    final text = log();
    expect(text, isNot(matches(RegExp(r' [+-]\d{2}:\d{2} (WARNING|ERROR) '))));
    expect(
      text,
      isNot(
        matches(
          RegExp(
            'title.?bar|setDark|PlatformException|MissingPluginException',
            caseSensitive: false,
          ),
        ),
      ),
    );
  }

  void expectNoNotification() {
    expect(notice, findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(Dialog), findsNothing);
  }

  group('F14 title bar', () {
    group('matches the app from the first frame', () {
      const cases = [
        // saved choice, Windows mode, version the app shows
        ('system', light, light),
        ('system', dark, dark),
        ('light', light, light),
        ('light', dark, light),
        ('dark', light, dark),
        ('dark', dark, dark),
      ];

      for (final (choice, mode, expected) in cases) {
        testWidgets('is ${expected.name} with $choice saved and Windows in '
            '${mode.name} mode', (tester) async {
          setWindowsTheme(tester, mode);
          saveChoice(choice);

          final window = await openApp(tester);

          expectFromTheStart(tester, window, expected);
        }, variant: windows);
      }

      const unusable = {
        'nothing is saved': null,
        'the saved theme is an unknown word': '{"theme":"blue"}',
        'the saved theme is a number': '{"theme":2}',
        'the saved file is damaged': '{"theme":"dark"',
      };

      for (final MapEntry(key: description, value: content)
          in unusable.entries) {
        for (final mode in Brightness.values) {
          testWidgets(
            'follows Windows in ${mode.name} mode when $description',
            (tester) async {
              setWindowsTheme(tester, mode);
              if (content != null) writeStore(content);

              final window = await openApp(tester);

              expectFromTheStart(tester, window, mode);
            },
            variant: windows,
          );
        }
      }

      testWidgets('is right while the first prices are still loading', (
        tester,
      ) async {
        saveChoice('dark');
        gate = Completer<void>();

        final window = await openApp(tester);

        expect(progress, findsOneWidget);
        expectFromTheStart(tester, window, dark);
        gate!.complete();
        await settle(tester);
      }, variant: windows);

      testWidgets('is right when the first load fails', (tester) async {
        saveChoice('dark');
        offline = true;

        final window = await openApp(tester);

        expect(find.text(offlineMessage), findsOneWidget);
        expectFromTheStart(tester, window, dark);
      }, variant: windows);
    });

    group('changes with the Theme switch', () {
      for (final mode in Brightness.values) {
        testWidgets('follows each segment with Windows in ${mode.name} mode', (
          tester,
        ) async {
          setWindowsTheme(tester, mode);
          final window = await openApp(tester);
          expectBoth(tester, window.calls, mode);
          await openPanel(tester);

          await pick(tester, 'Dark');
          expectBoth(tester, window.calls, dark);
          await pick(tester, 'Light');
          expectBoth(tester, window.calls, light);
          await pick(tester, 'Dark');
          expectBoth(tester, window.calls, dark);
          await pick(tester, 'System');
          expectBoth(tester, window.calls, mode);
          await pick(tester, 'Light');
          expectBoth(tester, window.calls, light);
          await pick(tester, 'System');
          expectBoth(tester, window.calls, mode);
        }, variant: windows);
      }

      testWidgets('ends on the last of several picks made without waiting', (
        tester,
      ) async {
        final window = await openApp(tester);
        await openPanel(tester);

        await tester.tap(themeSegment('Dark'));
        await tester.tap(themeSegment('Light'));
        await tester.tap(themeSegment('Dark'));
        await tester.pump(const Duration(seconds: 1));

        expectBoth(tester, window.calls, dark);

        await pickTheme(tester, 'Light');
        await pickTheme(tester, 'Dark');
        await pickTheme(tester, 'Light');
        await tester.pump(const Duration(seconds: 1));

        expectBoth(tester, window.calls, light);
      }, variant: windows);

      testWidgets('changes although the choice cannot be saved, and shows no '
          'error', (tester) async {
        final window = await openApp(tester);
        await openPanel(tester);
        faulty.fault = DiskFault.writeFails;

        await pick(tester, 'Dark');
        await settle(tester);

        expectBoth(tester, window.calls, dark);
        expectNoNotification();
      }, variant: windows);
    });

    group('after the app is reopened', () {
      const cases = [
        // picked, Windows mode, version after reopening
        ('Dark', light, dark),
        ('Light', dark, light),
      ];

      for (final (choice, mode, expected) in cases) {
        testWidgets(
          'is ${expected.name} from the start after $choice was picked, with '
          'Windows in ${mode.name} mode',
          (tester) async {
            setWindowsTheme(tester, mode);
            await openApp(tester);
            await openPanel(tester);
            await pick(tester, choice);
            await settle(tester);

            final window = await reopenApp(tester);

            expectFromTheStart(tester, window, expected);
          },
          variant: windows,
        );
      }

      testWidgets('follows the mode Windows changed to while the app was '
          'closed, with System', (tester) async {
        final first = await openApp(tester);
        expectBoth(tester, first.calls, light);
        await openPanel(tester);
        await pick(tester, 'Dark');
        await pick(tester, 'System');
        await settle(tester);
        setWindowsTheme(tester, dark);

        final window = await reopenApp(tester);

        expectFromTheStart(tester, window, dark);
      }, variant: windows);
    });

    group('when Windows changes its mode', () {
      testWidgets('follows within one second with System, both ways', (
        tester,
      ) async {
        final window = await openApp(tester);
        expectBoth(tester, window.calls, light);

        await switchWindows(tester, dark);
        expectBoth(tester, window.calls, dark);
        await switchWindows(tester, light);
        expectBoth(tester, window.calls, light);
        await switchWindows(tester, dark);
        expectBoth(tester, window.calls, dark);
      }, variant: windows);

      for (final (choice, kept) in const [('light', light), ('dark', dark)]) {
        testWidgets('stays ${kept.name} with $choice picked', (tester) async {
          saveChoice(choice);
          final window = await openApp(tester);

          await switchWindows(tester, dark);
          await switchWindows(tester, light);
          await switchWindows(tester, dark);

          expect(window.calls, everyElement(kept == dark));
          expectBoth(tester, window.calls, kept);
        }, variant: windows);
      }

      testWidgets('takes the mode of Windows when System is picked again after '
          'Windows changed', (tester) async {
        saveChoice('light');
        final window = await openApp(tester);
        await switchWindows(tester, dark);
        expectBoth(tester, window.calls, light);
        await openPanel(tester);

        await pick(tester, 'System');

        expectBoth(tester, window.calls, dark);
      }, variant: windows);
    });

    group('is not told again while the version stays the same', () {
      testWidgets('through loads, panels, a currency pick and picks that '
          'change nothing', (tester) async {
        final window = await openApp(tester);
        expect(window.calls, [false]);

        await tapAndSettle(tester, refresh);
        await tester.pump(const Duration(seconds: 61));
        await settle(tester);
        await pickCurrency(tester, 'SGD');
        await settle(tester);
        await openPanel(tester);
        await pick(tester, 'System');
        await pick(tester, 'Light');
        await pick(tester, 'Light');
        await pick(tester, 'System');

        expect(window.calls, [false]);
      }, variant: windows);

      testWidgets('once for each real change', (tester) async {
        final window = await openApp(tester);
        await openPanel(tester);

        await pick(tester, 'Dark');
        await pick(tester, 'Dark');
        await switchWindows(tester, dark);
        await pick(tester, 'System');
        expect(window.calls, [false, true]);

        await switchWindows(tester, light);
        await pick(tester, 'Light');

        expect(window.calls, [false, true, false]);
      }, variant: windows);

      testWidgets('when Windows changes while Dark is picked', (tester) async {
        saveChoice('dark');
        final window = await openApp(tester);
        expect(window.calls, [true]);

        await switchWindows(tester, dark);
        await switchWindows(tester, light);

        expect(window.calls, [true]);
      }, variant: windows);
    });

    group('changes apart from the price loading', () {
      testWidgets('changes while prices are loading, without another request', (
        tester,
      ) async {
        gate = Completer<void>();
        final window = await openApp(tester);
        await openPanel(tester);
        expect(progress, findsOneWidget);
        expect(requests, 1);

        await pick(tester, 'Dark');
        expectBoth(tester, window.calls, dark);
        await switchWindows(tester, dark);
        await pick(tester, 'Light');
        expectBoth(tester, window.calls, light);
        await pick(tester, 'System');
        expectBoth(tester, window.calls, dark);

        expect(progress, findsOneWidget);
        expect(requests, 1);
        gate!.complete();
        await settle(tester);
        expect(priceCard('BTC', '41,000.50', 'USD'), findsOneWidget);
        expectBoth(tester, window.calls, dark);
      }, variant: windows);

      testWidgets('changes while the first load has failed, and keeps the '
          'error', (tester) async {
        offline = true;
        final window = await openApp(tester);
        await openPanel(tester);

        await pick(tester, 'Dark');
        expectBoth(tester, window.calls, dark);
        await switchWindows(tester, dark);
        await pick(tester, 'Light');
        expectBoth(tester, window.calls, light);
        await pick(tester, 'System');
        expectBoth(tester, window.calls, dark);

        expect(find.text(offlineMessage), findsOneWidget);
        expect(requests, 1);
      }, variant: windows);

      testWidgets('changes with Windows while old prices and an error are '
          'shown', (tester) async {
        final window = await openApp(tester);
        status = 429;
        await tapAndSettle(tester, refresh);
        expect(find.text(rateLimitMessage), findsOneWidget);
        final shownLabel = labelText(tester);
        final sent = requests;

        await switchWindows(tester, dark);

        expectBoth(tester, window.calls, dark);
        expect(find.text(rateLimitMessage), findsOneWidget);
        expect(priceCard('BTC', '41,000.50', 'USD'), findsOneWidget);
        expect(labelText(tester), shownLabel);
        expect(requests, sent);
      }, variant: windows);
    });

    group('when the window cannot do it', () {
      testWidgets('keeps changing the colors when the window refuses, with no '
          'notification and nothing in the log', (tester) async {
        final window = await openApp(tester, refuses: true);
        expect(window.calls, isNotEmpty);
        expect(shown(tester), light);
        expectNoNotification();
        await openPanel(tester);

        await pick(tester, 'Dark');
        expectBoth(tester, window.calls, dark);
        await pick(tester, 'Light');
        expectBoth(tester, window.calls, light);
        await pick(tester, 'System');
        await switchWindows(tester, dark);
        expectBoth(tester, window.calls, dark);
        await settle(tester);

        expectNoNotification();
        expect(priceCard('BTC', '41,000.50', 'USD'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectNothingLoggedAboutTheBar();
      }, variant: windows);

      testWidgets('opens dark when the window refuses at the start', (
        tester,
      ) async {
        saveChoice('dark');

        final window = await openApp(tester, refuses: true);

        expectFromTheStart(tester, window, dark);
        expectNoNotification();
        expectNothingLoggedAboutTheBar();
      }, variant: windows);

      testWidgets('keeps changing the colors when no window listens, with no '
          'notification and nothing in the log', (tester) async {
        // An empty reply is how the engine says that nobody listens. Without
        // any mock a test frame never answers at all.
        const channel = 'bitcoin_ticker/title_bar';
        final messenger = tester.binding.defaultBinaryMessenger;
        var unheard = 0;
        messenger.setMockMessageHandler(channel, (_) async {
          unheard++;
          return null;
        });
        addTearDown(() => messenger.setMockMessageHandler(channel, null));
        await openApp(tester, hasWindow: false);
        await openPanel(tester);

        await pick(tester, 'Dark');
        expect(shown(tester), dark);
        await pick(tester, 'Light');
        expect(shown(tester), light);
        await pick(tester, 'System');
        await switchWindows(tester, dark);
        expect(shown(tester), dark);
        await settle(tester);

        expect(unheard, greaterThan(0), reason: 'the app never sent anything');
        expectNoNotification();
        expect(tester.takeException(), isNull);
        expectNothingLoggedAboutTheBar();
      }, variant: windows);
    });
  });
}
