import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/theme_picker.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/price_card.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';
import '../helpers/windows_theme.dart';

/// F14 (the `Theme` switch, following Windows, remembering the choice) from the
/// user's side: real DI graph from `init()`, only `http.Client`, `FileSystem`
/// and `Clock` are replaced. The colors of the light theme are in the
/// `light_theme_*` tests; the title bar is in `title_bar_flow_test.dart`.
void main() {
  final localAppData = Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';
  final logFolder = '$appFolder\\logs';

  const choices = ['System', 'Light', 'Dark'];
  const icons = {
    'System': Icons.desktop_windows_outlined,
    'Light': Icons.light_mode_outlined,
    'Dark': Icons.dark_mode_outlined,
  };
  const levels = ['Debug', 'Info', 'Warning', 'Error', 'Off'];
  const rateLimitMessage = 'Too many requests, try again in a minute';
  const light = Brightness.light;
  const dark = Brightness.dark;

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late DateTime clock;
  late bool offline;
  late int status;
  // While set, requests wait for it.
  Completer<void>? gate;
  late int requests;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  Future<void> bootApp({void Function(String)? console}) async {
    await init(console: console);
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
        requests++;
        // Every answer is different, so that a reload shows on the screen.
        final btc = 40000.5 + 1000 * requests;
        await gate?.future;
        if (offline) throw http.ClientException('Failed host lookup');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(
          '{"bitcoin":{"$currency":$btc},'
          '"ethereum":{"$currency":1466},"litecoin":{"$currency":39.36}}',
          status,
        );
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    faulty = FaultyFileSystem(disk, folder: storeFile);
    clock = DateTime(2026, 12, 30, 10, 15);
    offline = false;
    status = 200;
    gate = null;
    requests = 0;
    await bootApp();
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final notice = find.byType(ErrorNotice);
  final cards = find.byType(CryptoCard);
  final refresh = find.widgetWithIcon(IconButton, Icons.refresh);
  final label = find.textContaining('Prices from');
  final closeButton = find.byTooltip('Close');
  final progress = find.byType(LinearProgressIndicator);

  Finder inPanel(Finder matching) =>
      find.descendant(of: settingsPanel, matching: matching);

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  void setWindow(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// `createApp()`, waited for while the test clock runs.
  Future<MyApp> buildApp(WidgetTester tester) async {
    MyApp? app;
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    expect(app, isNotNull, reason: 'the app did not open');
    return app!;
  }

  Future<void> openApp(
    WidgetTester tester, {
    Size size = const Size(1280, 720),
    double textScale = 1,
  }) async {
    setWindow(tester, size, textScale: textScale);
    await tester.pumpWidget(await buildApp(tester));
    await settle(tester);
  }

  /// Closes the app and starts the DI graph again on the same disk.
  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    await sl.reset();
    requests = 0;
    await bootApp();
  }

  Future<void> reopenApp(WidgetTester tester) async {
    await closeApp(tester);
    await openApp(tester, size: tester.view.physicalSize);
  }

  Future<void> openPanel(WidgetTester tester) async {
    await openSettings(tester);
    await settle(tester);
    expect(settingsPanel, findsOneWidget);
  }

  Future<void> closePanel(WidgetTester tester) async {
    await tester.tap(closeButton);
    await settle(tester);
    expect(settingsPanel, findsNothing);
  }

  Future<void> pick(WidgetTester tester, String name) async {
    await pickTheme(tester, name);
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await settle(tester);
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await settle(tester);
  }

  /// Windows switches its app mode while the app is open; one second passes.
  Future<void> switchWindows(WidgetTester tester, Brightness mode) async {
    setWindowsTheme(tester, mode);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  void writeStore(String content) {
    disk.file(storeFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  Map<String, Object?> store() => disk.file(storeFile).existsSync()
      ? jsonDecode(disk.file(storeFile).readAsStringSync())
            as Map<String, Object?>
      : {};

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(PriceScreen))).brightness;

  /// What is on the screen now, four bytes a pixel.
  Future<ByteData> screenshot(WidgetTester tester) async {
    final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
    final data = await tester.runAsync(() async {
      final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
      final bytes = await image.toByteData();
      image.dispose();
      return bytes;
    });
    return data!;
  }

  List<int> pixels(WidgetTester tester, ByteData image, Rect rect) {
    final width = tester.view.physicalSize.width.toInt();
    final area = rect.intersect(Offset.zero & tester.view.physicalSize);
    return [
      for (var y = area.top.ceil(); y < area.bottom.floor(); y++)
        for (var x = area.left.ceil(); x < area.right.floor(); x++)
          image.getUint32((y * width + x) * 4),
    ];
  }

  /// The commonest color of [rect]: its fill.
  int fillOf(WidgetTester tester, ByteData image, Rect rect) {
    final counts = <int, int>{};
    for (final pixel in pixels(tester, image, rect)) {
      counts.update(pixel, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  int distance(int a, int b) => [
    for (final shift in [24, 16, 8])
      (((a >> shift) & 0xFF) - ((b >> shift) & 0xFF)).abs(),
  ].reduce((x, y) => x + y);

  /// The window is in [mode], both by its theme and by what a price card looks
  /// like. Only with no panel open: the dim layer (F18) covers the cards.
  Future<void> expectLooks(WidgetTester tester, Brightness mode) async {
    expect(shown(tester), mode);
    final image = await screenshot(tester);
    // The pixels are RGBA.
    final rgba = fillOf(tester, image, tester.getRect(cards.first));
    final card = Color.fromARGB(
      255,
      (rgba >> 24) & 0xFF,
      (rgba >> 16) & 0xFF,
      (rgba >> 8) & 0xFF,
    );
    expect(
      card.computeLuminance(),
      mode == light ? greaterThan(0.5) : lessThan(0.2),
      reason: 'a price card of the ${mode.name} theme is $card',
    );
  }

  /// In the open panel, the segment called [name] is filled and reported as
  /// checked, and no other is.
  Future<void> expectChosen(WidgetTester tester, String name) async {
    final semantics = tester.ensureSemantics();
    await tester.pump();
    for (final choice in choices) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(choice)),
        isSemantics(
          label: choice,
          hasCheckedState: true,
          isChecked: choice == name,
          isInMutuallyExclusiveGroup: true,
        ),
        reason: '$choice, with $name chosen',
      );
    }
    semantics.dispose();

    final image = await screenshot(tester);
    final fills = {
      for (final choice in choices)
        choice: fillOf(tester, image, tester.getRect(themeSegment(choice))),
    };
    for (final choice in choices) {
      if (choice == name) continue;
      expect(
        distance(fills[name]!, fills[choice]!),
        greaterThan(60),
        reason: '$name is not filled compared with $choice',
      );
    }
  }

  String labelText(WidgetTester tester) {
    final text = tester.widget<Text>(label);
    return text.data ?? text.textSpan!.toPlainText();
  }

  group('F14 theme switch in the Settings panel', () {
    for (final mode in Brightness.values) {
      testWidgets('shows System, Light and Dark with an icon and a word each, '
          'under Theme at the top of the panel, with Windows ${mode.name}', (
        tester,
      ) async {
        setWindowsTheme(tester, mode);
        await openApp(tester);

        await openPanel(tester);

        expect(find.byType(ThemePicker), findsOneWidget);
        expect(inPanel(find.text('Theme')), findsOneWidget);
        for (final choice in choices) {
          final segment = themeSegment(choice);
          expect(segment, findsOneWidget);
          expect(
            find.descendant(of: segment, matching: find.text(choice)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: segment, matching: find.byIcon(icons[choice]!)),
            findsOneWidget,
          );
        }
        final x = [
          for (final choice in choices)
            tester.getCenter(themeSegment(choice)).dx,
        ];
        expect(x[0], lessThan(x[1]));
        expect(x[1], lessThan(x[2]));

        double top(Finder finder) => tester.getTopLeft(finder).dy;
        expect(
          top(inPanel(find.text('Settings'))),
          lessThan(top(inPanel(find.text('Theme')))),
        );
        expect(
          tester.getRect(inPanel(find.text('Theme'))).bottom,
          lessThanOrEqualTo(top(themeSegment('System'))),
        );
        expect(
          tester.getRect(themeSegment('System')).bottom,
          lessThanOrEqualTo(top(inPanel(find.text('Log level')))),
        );
        await expectChosen(tester, 'System');
      }, variant: windows);
    }

    testWidgets('changes the window at once on each pick and stays open', (
      tester,
    ) async {
      await openApp(tester);
      for (final (name, mode) in const [
        ('Dark', dark),
        ('Light', light),
        ('Dark', dark),
        ('System', light),
      ]) {
        await openPanel(tester);

        await pick(tester, name);

        expect(settingsPanel, findsOneWidget);
        expect(shown(tester), mode, reason: name);
        await expectChosen(tester, name);
        expect(store()['theme'], name.toLowerCase());
        await closePanel(tester);
        await expectLooks(tester, mode);
      }
    }, variant: windows);

    testWidgets('keeps the last of several quick picks', (tester) async {
      await openApp(tester);
      await openPanel(tester);

      for (final name in ['Dark', 'Light', 'System', 'Dark']) {
        await tester.tap(themeSegment(name));
      }
      await settle(tester);

      expect(shown(tester), dark);
      await expectChosen(tester, 'Dark');
      expect(store()['theme'], 'dark');
      await reopenApp(tester);
      await expectLooks(tester, dark);
    }, variant: windows);

    testWidgets('keeps the theme and a log level picked right after it', (
      tester,
    ) async {
      await openApp(tester);
      await openPanel(tester);

      await tester.tap(themeSegment('Dark'));
      await tester.tap(levelSegment('Debug'));
      await settle(tester);

      expect(store()['theme'], 'dark');
      expect(store()['log_level'], 'debug');
      await pick(tester, 'Light');
      expect(store()['log_level'], 'debug');
    }, variant: windows);

    testWidgets('is not part of the Console log level panel', (tester) async {
      await sl.reset();
      await bootApp(console: (_) {});
      await openApp(tester);

      await pressConsoleShortcut(tester);
      await settle(tester);

      expect(consoleLevelPanel, findsOneWidget);
      expect(find.byType(ThemePicker), findsNothing);
    }, variant: windows);
  });

  group('F14 the panel with the switch stays whole (F16)', () {
    void expectInWindow(WidgetTester tester, Finder target, String what) {
      final window = (Offset.zero & tester.view.physicalSize).inflate(0.01);
      final rect = tester.getRect(target);
      expect(
        window.expandToInclude(rect),
        window,
        reason: '$what leaves the window: $rect',
      );
    }

    Finder panelGlass() => find
        .ancestor(
          of: inPanel(find.text('Settings')),
          matching: find.byType(BackdropFilter),
        )
        .first;

    void expectPanelWhole(WidgetTester tester) {
      expect(tester.takeException(), isNull);
      expectInWindow(tester, panelGlass(), 'the panel');
      final rect = tester.getRect(panelGlass());
      final window = tester.view.physicalSize;
      expect(rect.center.dx, closeTo(window.width / 2, 2));
      expect(rect.center.dy, closeTo(window.height / 2, 2));
      final parts = <String, Finder>{
        for (final choice in choices) choice: themeSegment(choice),
        for (final level in levels) level: levelSegment(level),
        'the close button': closeButton,
      };
      for (final MapEntry(key: name, value: part) in parts.entries) {
        expect(part.hitTestable(), findsOneWidget, reason: name);
        expectInWindow(tester, part, name);
      }
      expectInWindow(tester, inPanel(find.text('Theme')), 'the Theme label');
      expectInWindow(tester, openFolderButton, 'Open log folder');
      for (final state in tester.stateList<ScrollableState>(
        find.descendant(of: settingsPanel, matching: find.byType(Scrollable)),
      )) {
        expect(state.position.maxScrollExtent, lessThanOrEqualTo(0.01));
      }
      for (final element in inPanel(
        find.byType(RichText),
      ).evaluate().toList()) {
        final paragraph = element.renderObject! as RenderParagraph;
        final text = paragraph.text.toPlainText();
        expect(paragraph.didExceedMaxLines, isFalse, reason: '"$text" is cut');
        expect(
          paragraph.getMaxIntrinsicHeight(paragraph.size.width),
          lessThanOrEqualTo(paragraph.size.height + 0.5),
          reason: '"$text" gets less height than it needs',
        );
        expect(
          paragraph.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(paragraph.size.width + 0.5),
          reason: '"$text" gets less width than its longest word',
        );
      }
    }

    for (final size in const [
      Size(350, 470),
      Size(540, 470),
      Size(1280, 720),
    ]) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      for (final failed in [false, true]) {
        testWidgets('at $at'
            '${failed ? ', over the error notice' : ''}, with every theme and '
            'every level picked', (tester) async {
          await openApp(tester, size: size);
          if (failed) {
            status = 429;
            await tapAndSettle(tester, refresh);
          }
          await openPanel(tester);
          expectPanelWhole(tester);

          for (final choice in choices) {
            await pick(tester, choice);
            for (final level in levels) {
              await pickLogLevel(tester, level);
              await settle(tester);
              expectPanelWhole(tester);
            }
          }
        }, variant: windows);
      }

      testWidgets('at $at when the log cannot be written', (tester) async {
        disk.file(logFolder).createSync(recursive: true);
        status = 429;
        await openApp(tester, size: size);
        await openPanel(tester);
        expect(
          inPanel(find.text('Cannot write to the log folder')),
          findsOneWidget,
        );

        for (final choice in choices) {
          await pick(tester, choice);
          expectPanelWhole(tester);
        }
      }, variant: windows);
    }

    testWidgets('scrolls inside itself at large text', (tester) async {
      await openApp(tester, size: const Size(350, 470), textScale: 2);
      await openPanel(tester);
      expect(tester.takeException(), isNull);
      expectInWindow(tester, panelGlass(), 'the panel');

      await tester.ensureVisible(themeSegment('Dark'));
      await settle(tester);
      await pick(tester, 'Dark');
      expect(shown(tester), dark);

      await tester.ensureVisible(openFolderButton);
      await settle(tester);
      expect(openFolderButton.hitTestable(), findsOneWidget);
      expectInWindow(tester, panelGlass(), 'the panel');
    }, variant: windows);
  });

  group('F14 keyboard and screen reader', () {
    Future<void> openByKeyboard(WidgetTester tester) async {
      await tabTo(tester, settingsButton);
      await press(tester, LogicalKeyboardKey.enter);
      expect(settingsPanel, findsOneWidget);
    }

    for (final (name, key) in const [
      ('Enter', LogicalKeyboardKey.enter),
      ('Space', LogicalKeyboardKey.space),
    ]) {
      testWidgets('arrows move between the segments without picking; $name '
          'picks', (tester) async {
        await openApp(tester);
        await openByKeyboard(tester);
        await tabTo(tester, themeSegment('System'));

        await press(tester, LogicalKeyboardKey.arrowRight);
        await press(tester, LogicalKeyboardKey.arrowRight);
        expect(holdsFocus(tester, themeSegment('Dark')), isTrue);
        expect(shown(tester), light);
        expect(store()['theme'], isNull);
        await expectChosen(tester, 'System');

        await press(tester, key);
        expect(shown(tester), dark);
        expect(store()['theme'], 'dark');
        await expectChosen(tester, 'Dark');
        expect(settingsPanel, findsOneWidget);

        await press(tester, LogicalKeyboardKey.arrowLeft);
        expect(holdsFocus(tester, themeSegment('Light')), isTrue);
        expect(shown(tester), dark);
        await press(tester, key);
        expect(shown(tester), light);
        await expectChosen(tester, 'Light');
      }, variant: windows);
    }

    testWidgets('Tab and Shift+Tab stay inside the panel and stop on the '
        'chosen theme segment', (tester) async {
      await openApp(tester);
      await openByKeyboard(tester);
      await tabTo(tester, themeSegment('System'));
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.enter);

      for (final backwards in [false, true]) {
        if (backwards) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        final reached = <String>{};
        for (var i = 0; i < 12; i++) {
          await press(tester, LogicalKeyboardKey.tab);
          expect(
            holdsFocus(tester, settingsPanel),
            isTrue,
            reason: 'focus left the panel after ${i + 1} Tabs',
          );
          for (final choice in choices) {
            if (holdsFocus(tester, themeSegment(choice))) reached.add(choice);
          }
        }
        if (backwards) {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        }
        expect(reached, {'Light'}, reason: 'backwards: $backwards');
      }
    }, variant: windows);

    for (final mode in Brightness.values) {
      testWidgets('always shows which theme segment has the focus, with '
          'Windows ${mode.name}', (tester) async {
        setWindowsTheme(tester, mode);
        await openApp(tester);
        await openByKeyboard(tester);
        await tabTo(tester, themeSegment('System'));
        await settle(tester);

        for (final (key, name) in [
          (LogicalKeyboardKey.arrowRight, 'Light'),
          (LogicalKeyboardKey.arrowRight, 'Dark'),
          (LogicalKeyboardKey.arrowLeft, 'Light'),
          (LogicalKeyboardKey.arrowLeft, 'System'),
        ]) {
          final before = await screenshot(tester);
          await press(tester, key);
          final after = await screenshot(tester);
          expect(holdsFocus(tester, themeSegment(name)), isTrue);
          final area = tester.getRect(themeSegment(name)).inflate(4);
          expect(
            pixels(tester, after, area),
            isNot(equals(pixels(tester, before, area))),
            reason: 'nothing marks the focus on $name',
          );
        }
      }, variant: windows);
    }

    testWidgets('Esc after a pick closes the panel and gives the focus back to '
        'the settings button', (tester) async {
      await openApp(tester);
      await openByKeyboard(tester);
      await tabTo(tester, themeSegment('System'));
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.enter);

      await press(tester, LogicalKeyboardKey.escape);
      expect(settingsPanel, findsNothing);
      await press(tester, LogicalKeyboardKey.enter);

      expect(settingsPanel, findsOneWidget);
      await expectChosen(tester, 'Dark');
    }, variant: windows);

    testWidgets('the screen reader knows the group, each segment and the '
        'chosen one', (tester) async {
      final semantics = tester.ensureSemantics();
      await openApp(tester);
      await openPanel(tester);

      expect(find.bySemanticsLabel('Theme'), findsWidgets);
      for (final chosen in ['System', 'Dark', 'Light']) {
        await pick(tester, chosen);
        for (final choice in choices) {
          expect(
            tester.getSemantics(find.bySemanticsLabel(choice)),
            isSemantics(
              label: choice,
              hasCheckedState: true,
              isChecked: choice == chosen,
              isInMutuallyExclusiveGroup: true,
              hasTapAction: true,
            ),
            reason: '$choice, with $chosen chosen',
          );
        }
      }
      semantics.dispose();
    }, variant: windows);
  });

  group('F14 follows Windows when System is chosen', () {
    for (final mode in Brightness.values) {
      testWidgets('opens in the ${mode.name} theme when Windows is '
          '${mode.name} and nothing was picked', (tester) async {
        setWindowsTheme(tester, mode);

        await openApp(tester);

        await expectLooks(tester, mode);
      }, variant: windows);
    }

    testWidgets('changes within a second each time Windows changes', (
      tester,
    ) async {
      await openApp(tester);

      for (final mode in [dark, light, dark]) {
        await switchWindows(tester, mode);

        await expectLooks(tester, mode);
      }
      expect(store()['theme'], isNull);
    }, variant: windows);

    testWidgets('changes with Windows while the panel is open, and System '
        'stays chosen', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      await pick(tester, 'System');

      for (final mode in [dark, light]) {
        await switchWindows(tester, mode);

        expect(shown(tester), mode);
        expect(settingsPanel, findsOneWidget);
        await expectChosen(tester, 'System');
      }
      // Picking what is already chosen need not write anything.
      expect(store()['theme'], anyOf(isNull, 'system'));
    }, variant: windows);

    for (final (name, own, other) in const [
      ('Light', light, dark),
      ('Dark', dark, light),
    ]) {
      testWidgets('keeps $name whatever Windows does', (tester) async {
        setWindowsTheme(tester, own);
        await openApp(tester);
        await openPanel(tester);
        await pick(tester, name);
        await closePanel(tester);

        for (final mode in [other, own, other]) {
          await switchWindows(tester, mode);

          await expectLooks(tester, own);
        }
      }, variant: windows);
    }

    testWidgets('takes the mode Windows has by now when System is picked '
        'again', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      await pick(tester, 'Light');
      await switchWindows(tester, dark);
      expect(shown(tester), light);

      await pick(tester, 'System');

      expect(shown(tester), dark);
      await closePanel(tester);
      await switchWindows(tester, light);
      await expectLooks(tester, light);
    }, variant: windows);
  });

  group('F14 remembers the choice', () {
    // The saved theme is the opposite of the Windows mode, so that the default
    // cannot pass for it.
    for (final (name, mode, windowsMode) in const [
      ('Light', light, dark),
      ('Dark', dark, light),
    ]) {
      testWidgets('$name is there from the first frame of the next start, with '
          'Windows ${windowsMode.name}', (tester) async {
        setWindowsTheme(tester, windowsMode);
        await openApp(tester);
        await openPanel(tester);
        await pick(tester, name);
        await closeApp(tester);

        final app = await buildApp(tester);
        await tester.pumpWidget(app);

        await expectLooks(tester, mode);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 10));
          expect(shown(tester), mode, reason: 'frame ${i + 2}');
        }
        await openPanel(tester);
        await expectChosen(tester, name);
      }, variant: windows);
    }

    testWidgets('System is still chosen after a restart and follows the mode '
        'Windows has then', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      await pick(tester, 'Dark');
      await pick(tester, 'System');
      await closeApp(tester);
      setWindowsTheme(tester, dark);

      await tester.pumpWidget(await buildApp(tester));

      await expectLooks(tester, dark);
      await openPanel(tester);
      await expectChosen(tester, 'System');
    }, variant: windows);

    final unusable = <String, void Function()>{
      'nothing was ever saved': () {},
      'the saved theme is an unknown word': () =>
          writeStore('{"theme":"blue"}'),
      'the saved theme has other capitals': () =>
          writeStore('{"theme":"Dark"}'),
      'the saved theme is not a string': () => writeStore('{"theme":2}'),
      'the saved theme is null': () => writeStore('{"theme":null}'),
      'the file is broken': () => writeStore('{"theme":"light",'),
      'the file cannot be read': () =>
          disk.directory(storeFile).createSync(recursive: true),
    };
    for (final MapEntry(key: description, value: prepare) in unusable.entries) {
      testWidgets('uses System, with no error about it, when $description', (
        tester,
      ) async {
        prepare();
        setWindowsTheme(tester, dark);

        await openApp(tester);

        await expectLooks(tester, dark);
        expect(notice, findsNothing);
        await switchWindows(tester, light);
        await expectLooks(tester, light);
        await openPanel(tester);
        await expectChosen(tester, 'System');
      }, variant: windows);
    }

    testWidgets('uses System after 5 seconds when the disk hangs, and keeps '
        'what was saved', (tester) async {
      writeStore('{"theme":"light"}');
      faulty.fault = DiskFault.hangs;
      setWindowsTheme(tester, dark);
      setWindow(tester, const Size(1280, 720));
      MyApp? app;
      unawaited(createApp().then((value) => app = value));

      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(app, isNotNull, reason: 'the app did not open');
      await tester.pumpWidget(app!);
      await settle(tester);

      expect(shown(tester), dark);
      faulty
        ..fault = DiskFault.none
        ..releaseHung();
      await settle(tester);
      expect(store()['theme'], 'light');
    }, variant: windows);

    testWidgets('leaves the currency and the prices saved by 1.3.0 as they '
        'were', (tester) async {
      writeStore(
        jsonEncode({
          'selected_currency': 'SGD',
          'rates': {
            'SGD': {
              'loaded_at': '2026-12-29T03:00:00.000Z',
              'prices': {'BTC': 51000.5, 'ETH': 1300.5, 'LTC': 33.5},
            },
          },
        }),
      );
      offline = true;

      void expectSaved() {
        expect(
          find.descendant(of: currencyButton, matching: find.text('SGD')),
          findsOneWidget,
        );
        expect(priceCard('BTC', '51,000.50', 'SGD'), findsOneWidget);
        expect(priceCard('ETH', '1,300.50', 'SGD'), findsOneWidget);
        expect(priceCard('LTC', '33.50', 'SGD'), findsOneWidget);
      }

      await openApp(tester);
      expectSaved();
      await openPanel(tester);
      await expectChosen(tester, 'System');
      await pick(tester, 'Dark');
      expectSaved();

      await closeApp(tester);
      await openApp(tester);

      expectSaved();
      await expectLooks(tester, dark);
    }, variant: windows);

    testWidgets('keeps a theme that cannot be saved until the app closes, with '
        'no error', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      faulty.fault = DiskFault.writeFails;

      await pick(tester, 'Dark');

      expect(shown(tester), dark);
      await expectChosen(tester, 'Dark');
      expect(notice, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('ould not'), findsNothing);
      expect(find.textContaining('annot'), findsNothing);
      await closePanel(tester);
      await tester.pump(const Duration(seconds: 61));
      await settle(tester);
      await switchWindows(tester, light);
      await expectLooks(tester, dark);
      expect(notice, findsNothing);

      faulty.fault = DiskFault.none;
      await reopenApp(tester);
      await expectLooks(tester, light);
    }, variant: windows);

    testWidgets('saves the next pick once the disk works again', (
      tester,
    ) async {
      await openApp(tester);
      await openPanel(tester);
      faulty.fault = DiskFault.writeFails;
      await pick(tester, 'Light');
      faulty.fault = DiskFault.none;

      await pick(tester, 'Dark');
      await reopenApp(tester);

      await expectLooks(tester, dark);
    }, variant: windows);
  });

  group('F14 the theme changes apart from the price loading', () {
    final ways = <String, Future<void> Function(WidgetTester)>{
      'a pick in the panel': (tester) async {
        await openPanel(tester);
        await pick(tester, 'Dark');
        expect(settingsPanel, findsOneWidget);
        await closePanel(tester);
      },
      'a change of Windows': (tester) => switchWindows(tester, dark),
    };

    for (final MapEntry(key: way, value: change) in ways.entries) {
      testWidgets('$way sends no request and keeps the prices and the time '
          'label', (tester) async {
        await openApp(tester);
        final time = labelText(tester);
        clock = clock.add(const Duration(minutes: 5));

        await change(tester);

        await expectLooks(tester, dark);
        expect(requests, 1);
        expect(progress, findsNothing);
        expect(priceCard('BTC', '41,000.50', 'USD'), findsOneWidget);
        expect(labelText(tester), time);
      }, variant: windows);

      testWidgets('$way does not restart the 60 seconds', (tester) async {
        await openApp(tester);
        await tester.pump(const Duration(seconds: 40));

        await change(tester);
        // About 57 seconds after the load at most.
        await tester.pump(const Duration(seconds: 14));
        expect(requests, 1);
        await tester.pump(const Duration(seconds: 6));
        await settle(tester);

        expect(requests, 2);
        expect(priceCard('BTC', '42,000.50', 'USD'), findsOneWidget);
        expect(shown(tester), dark);
      }, variant: windows);

      testWidgets('$way keeps the error notice, the old prices and the time '
          'label', (tester) async {
        await openApp(tester);
        final time = labelText(tester);
        status = 429;
        clock = clock.add(const Duration(minutes: 5));
        await tapAndSettle(tester, refresh);
        expect(find.text(rateLimitMessage), findsOneWidget);
        expect(labelText(tester), time);

        await change(tester);

        await expectLooks(tester, dark);
        expect(find.text(rateLimitMessage), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
        expect(priceCard('BTC', '41,000.50', 'USD'), findsOneWidget);
        expect(labelText(tester), time);
        expect(requests, 2);
      }, variant: windows);

      testWidgets('$way works while a load is running', (tester) async {
        gate = Completer<void>();
        await openApp(tester);
        expect(progress, findsOneWidget);

        await change(tester);

        expect(shown(tester), dark);
        expect(progress, findsOneWidget);
        expect(requests, 1);
        gate!.complete();
        gate = null;
        await settle(tester);
        expect(priceCard('BTC', '41,000.50', 'USD'), findsOneWidget);
        await expectLooks(tester, dark);
      }, variant: windows);

      testWidgets('$way works when there is no price at all', (tester) async {
        offline = true;
        await openApp(tester);
        expect(notice, findsOneWidget);

        await change(tester);

        await expectLooks(tester, dark);
        expect(notice, findsOneWidget);
        expect(requests, 1);
      }, variant: windows);
    }
  });
}
