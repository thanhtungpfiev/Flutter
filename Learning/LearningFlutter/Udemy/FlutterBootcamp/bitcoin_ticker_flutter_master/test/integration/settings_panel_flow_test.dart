import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/core/platform/folder_opener.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/log_disk.dart' show withoutColor, withoutLocation;
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';

/// F16 (settings button, `Settings` panel, console log level panel) from the
/// user's side: real DI graph from `init()`, only `http.Client`, `FileSystem`,
/// `Clock` and `FolderOpener` are replaced. What each level writes, the levels
/// kept across restarts in the file and the console of a run from source are in
/// `log_level_flow_test.dart`.
void main() {
  final localAppData = io.Platform.environment['LOCALAPPDATA']!;
  final appFolder = '$localAppData\\bitcoin_ticker';
  final storeFile = '$appFolder\\local_store.json';
  final logFolder = '$appFolder\\logs';
  const shownFolder = r'%LOCALAPPDATA%\bitcoin_ticker\logs';

  const levels = ['Debug', 'Info', 'Warning', 'Error', 'Off'];
  const fileSentences = {
    'Debug': 'Everything, including requests and file access',
    'Info': 'App start, price loads and all problems',
    'Warning': 'Problems the app recovered from, and errors',
    'Error': 'Only failures',
    'Off': 'Nothing is written to the log',
  };
  final consoleSentences = {
    for (final MapEntry(:key, :value) in fileSentences.entries)
      key: key == 'Off' ? 'Nothing is printed to the console' : value,
  };
  const cannotWrite = 'Cannot write to the log folder';
  const rateLimitMessage = 'Too many requests, try again in a minute';
  const triangles = [
    Icons.warning,
    Icons.warning_rounded,
    Icons.warning_outlined,
    Icons.warning_sharp,
    Icons.warning_amber,
    Icons.warning_amber_rounded,
    Icons.warning_amber_outlined,
    Icons.warning_amber_sharp,
  ];

  late MemoryFileSystem disk;
  late FaultyFileSystem faulty;
  late DateTime clock;
  late bool offline;
  late int status;
  // While set, requests wait for it.
  Completer<void>? gate;
  late int requests;
  // The paths File Explorer was asked to open.
  late List<String> opened;
  Object? openerError;
  // The events the console received since the last start of the app.
  late List<String> console;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  Future<void> bootApp({bool release = false}) async {
    final events = <String>[];
    console = events;
    await init(console: release ? null : events.add);
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => faulty);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => clock,
    );
    await sl.unregister<FolderOpener>();
    sl.registerLazySingleton<FolderOpener>(
      () => (path) async {
        opened.add(path);
        if (openerError case final error?) throw error;
      },
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        requests++;
        await gate?.future;
        if (offline) throw http.ClientException('Failed host lookup');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(
          '{"bitcoin":{"$currency":99999999.99},'
          '"ethereum":{"$currency":1466},"litecoin":{"$currency":39.36}}',
          status,
        );
      }),
    );
  }

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    faulty = FaultyFileSystem(disk, folder: logFolder);
    clock = DateTime(2026, 12, 28, 14, 5, 32, 123);
    offline = false;
    status = 200;
    gate = null;
    requests = 0;
    opened = [];
    openerError = null;
    await bootApp();
  });

  tearDown(() => sl.reset());

  /// Starts the DI graph again as a release build has it: no console.
  Future<void> startAsRelease() async {
    await sl.reset();
    await bootApp(release: true);
  }

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final notice = find.byType(ErrorNotice);
  final cards = find.byType(CryptoCard);
  final refresh = find.widgetWithIcon(IconButton, Icons.refresh);
  final retry = find.widgetWithText(TextButton, 'Retry');
  final label = find.textContaining('Prices from');
  final gear = find.byTooltip('Settings');
  final closeButton = find.byTooltip('Close');

  Finder inPanel(Finder matching) =>
      find.descendant(of: settingsPanel, matching: matching);
  Finder inConsolePanel(Finder matching) =>
      find.descendant(of: consoleLevelPanel, matching: matching);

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

  Future<void> openApp(
    WidgetTester tester, {
    Size size = const Size(1280, 720),
    double textScale = 1,
  }) async {
    setWindow(tester, size, textScale: textScale);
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
    requests = 0;
    await bootApp();
    await openApp(tester, size: tester.view.physicalSize);
  }

  Future<void> openPanel(WidgetTester tester) async {
    await openSettings(tester);
    await settle(tester);
    expect(settingsPanel, findsOneWidget);
  }

  Future<void> shortcut(WidgetTester tester) async {
    await pressConsoleShortcut(tester);
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String level) async {
    await pickLogLevel(tester, level);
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

  Future<void> closePanel(WidgetTester tester) async {
    await tapAndSettle(tester, closeButton);
    expect(settingsPanel, findsNothing);
    expect(consoleLevelPanel, findsNothing);
  }

  void writeStore(String content) {
    disk.file(storeFile)
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  void seedLevels({String? file, String? console}) => writeStore(
    jsonEncode({
      'selected_currency': 'USD',
      'log_level': ?file,
      'console_log_level': ?console,
    }),
  );

  Map<String, Object?> store() => disk.file(storeFile).existsSync()
      ? jsonDecode(disk.file(storeFile).readAsStringSync())
            as Map<String, Object?>
      : {};

  List<String> logNames() {
    final directory = disk.directory(logFolder);
    if (!directory.existsSync()) return [];
    return [
      for (final entity in directory.listSync())
        if (entity is File && entity.basename.endsWith('.log')) entity.basename,
    ]..sort();
  }

  String logText() => [
    for (final name in logNames())
      disk.file('$logFolder\\$name').readAsStringSync(),
  ].join();

  List<String> fileLines() =>
      const LineSplitter().convert(withoutLocation(logText()));

  List<String> consoleLines() => [
    for (final event in console) withoutLocation(withoutColor(event)),
  ];

  /// The level changes of the file, without their timestamps.
  List<String> levelChanges() => [
    for (final line in fileLines())
      if (line.contains('Log level changed'))
        line.substring(line.indexOf('Log level changed')),
  ];

  /// The segment called [name] is the chosen one, and no other is.
  void expectChosen(WidgetTester tester, String name) {
    for (final level in levels) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(level)),
        isSemantics(
          label: level,
          hasCheckedState: true,
          isChecked: level == name,
          isInMutuallyExclusiveGroup: true,
        ),
        reason: '$level, with $name chosen',
      );
    }
  }

  /// Checks the chosen segment through the screen reader tree, and leaves the
  /// tree off again.
  void expectLevel(WidgetTester tester, String name) {
    final semantics = tester.ensureSemantics();
    expectChosen(tester, name);
    semantics.dispose();
  }

  void expectInfo(String name, String value) {
    expect(inPanel(find.text(name)), findsOneWidget);
    expect(
      inPanel(find.textContaining(value)),
      findsOneWidget,
      reason: '$name should read $value',
    );
  }

  /// Opens the panel of a fresh look at the disk and reads `Size`.
  Future<void> expectSize(WidgetTester tester, String size) async {
    await openPanel(tester);
    expectInfo('Size', '$size of 50 MB');
    await closePanel(tester);
  }

  /// The glass of the panel whose title is [title].
  Finder glassOf(Finder content) =>
      find.ancestor(of: content, matching: find.byType(BackdropFilter)).first;

  Finder settingsGlass() => glassOf(inPanel(find.text('Settings')));
  Finder consoleGlass() =>
      glassOf(inConsolePanel(find.text('Console log level')));

  void expectInWindow(WidgetTester tester, Rect rect, String what) {
    final window = (Offset.zero & tester.view.physicalSize).inflate(0.01);
    expect(
      window.expandToInclude(rect),
      window,
      reason: '$what leaves the window: $rect',
    );
  }

  void expectApart(Rect a, Rect b, String reason) {
    final shared = a.intersect(b);
    expect(
      shared.width > 0.01 && shared.height > 0.01,
      isFalse,
      reason: '$reason: $a over $b',
    );
  }

  /// The texts of [card], without the coin sign drawn behind them.
  List<Rect> textRectsOf(WidgetTester tester, Finder card) => [
    for (final element
        in find
            .descendant(of: card, matching: find.byType(RichText))
            .evaluate())
      if (!const {
        '₿',
        'Ξ',
        'Ł',
      }.contains((element.renderObject! as RenderParagraph).text.toPlainText()))
        tester.getRect(find.byElementPredicate((e) => e == element)),
  ];

  void expectWholeTexts(WidgetTester tester, Finder within) {
    final texts = find.descendant(of: within, matching: find.byType(RichText));
    expect(texts, findsWidgets);
    for (final element in texts.evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final shown = paragraph.text.toPlainText();
      expect(paragraph.didExceedMaxLines, isFalse, reason: '"$shown" is cut');
      expect(
        paragraph.getMaxIntrinsicHeight(paragraph.size.width),
        lessThanOrEqualTo(paragraph.size.height + 0.5),
        reason: '"$shown" gets less height than it needs',
      );
      expect(
        paragraph.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: '"$shown" gets less width than its longest word',
      );
    }
  }

  void expectNoScroll(WidgetTester tester) {
    for (final state in tester.stateList<ScrollableState>(
      find.byType(Scrollable),
    )) {
      expect(state.position.maxScrollExtent, lessThanOrEqualTo(0.01));
    }
  }

  /// The whole panel is in the middle of the window, nothing of it cut or to
  /// be scrolled to.
  void expectPanelWhole(WidgetTester tester, Finder panel, Finder glass) {
    expect(tester.takeException(), isNull);
    final rect = tester.getRect(glass);
    expectInWindow(tester, rect, 'the panel');
    final window = tester.view.physicalSize;
    expect(rect.center.dx, closeTo(window.width / 2, 2));
    expect(rect.center.dy, closeTo(window.height / 2, 2));
    for (final level in levels) {
      expect(levelSegment(level).hitTestable(), findsOneWidget, reason: level);
      expectInWindow(tester, tester.getRect(levelSegment(level)), level);
    }
    expect(closeButton.hitTestable(), findsOneWidget);
    for (final state in tester.stateList<ScrollableState>(
      find.descendant(of: panel, matching: find.byType(Scrollable)),
    )) {
      expect(state.position.maxScrollExtent, lessThanOrEqualTo(0.01));
    }
    expectWholeTexts(tester, panel);
  }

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

  Rect focusRect() {
    final box =
        FocusManager.instance.primaryFocus!.context!.findRenderObject()!
            as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  bool focusIsWithin(WidgetTester tester, Finder target) {
    final wanted = tester.element(target);
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    var found = context == wanted;
    context.visitAncestorElements((element) {
      found = found || element == wanted;
      return !found;
    });
    return found;
  }

  group('F16 settings button', () {
    testWidgets('shows the tooltip Settings when the mouse is over it', (
      tester,
    ) async {
      await openApp(tester);
      expect(find.text('Settings'), findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(tester.getCenter(gear));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Settings'), findsOneWidget);
    }, variant: windows);

    for (final size in const [
      Size(350, 470),
      Size(540, 470),
      Size(1280, 720),
    ]) {
      for (final failed in [false, true]) {
        testWidgets('sits top right above the cards with everything whole and '
            'nothing to scroll at ${size.width.toInt()}x${size.height.toInt()}'
            '${failed ? ', with the error notice' : ''}', (tester) async {
          await openApp(tester, size: size);
          if (failed) {
            status = 429;
            await tapAndSettle(tester, refresh);
            expect(find.text(rateLimitMessage), findsOneWidget);
          }

          expect(tester.takeException(), isNull);
          expect(gear.hitTestable(), findsOneWidget);
          final button = tester.getRect(gear);
          expectInWindow(tester, button, 'the settings button');
          expect(size.width - button.right, inInclusiveRange(0, 32));
          expect(button.top, inInclusiveRange(0, 32));
          expect(cards, findsNWidgets(3));
          final others = <String, Rect>{
            for (var i = 0; i < 3; i++) 'card $i': tester.getRect(cards.at(i)),
            'the bar': tester.getRect(glassOf(currencyButton)),
            if (failed) 'the notice': tester.getRect(glassOf(retry)),
          };
          for (final MapEntry(key: name, value: rect) in others.entries) {
            expectInWindow(tester, rect, name);
            expectApart(button, rect, 'the settings button over $name');
          }
          for (var i = 0; i < 3; i++) {
            final card = others['card $i']!;
            expect(button.bottom, lessThanOrEqualTo(card.top + 0.01));
            // Only the minimum size asks that no part covers another (F16);
            // wider, the glass may lie on the empty foot of a card (F13).
            final covered = size.width == 350
                ? [card]
                : textRectsOf(tester, cards.at(i));
            for (final rect in covered) {
              expectApart(rect, others['the bar']!, 'the bar over card $i');
              if (failed) {
                expectApart(
                  rect,
                  others['the notice']!,
                  'the notice over card $i',
                );
              }
            }
          }
          expectNoScroll(tester);

          await openPanel(tester);
        }, variant: windows);
      }
    }

    testWidgets('opens the panel while the first load runs', (tester) async {
      gate = Completer<void>();
      await openApp(tester);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(gear.hitTestable(), findsOneWidget);

      await openPanel(tester);

      gate!.complete();
      gate = null;
      await settle(tester);
      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    testWidgets(
      'opens the panel when the app has no prices and shows an error',
      (tester) async {
        offline = true;
        await openApp(tester);
        expect(notice, findsOneWidget);
        expect(gear.hitTestable(), findsOneWidget);

        await openPanel(tester);
      },
      variant: windows,
    );

    testWidgets('stays in reach when large text makes the screen scroll', (
      tester,
    ) async {
      await openApp(tester, size: const Size(350, 470), textScale: 2);
      final mouse = TestPointer(9, PointerDeviceKind.mouse)
        ..hover(const Offset(175, 120));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 5000)));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(gear.hitTestable(), findsOneWidget);
      await openPanel(tester);
    }, variant: windows);
  });

  group('F16 Settings panel', () {
    testWidgets('lies on glass in the middle of the window, over the prices, '
        'with five levels and the information', (tester) async {
      await openApp(tester);

      await openPanel(tester);

      expect(inPanel(find.text('Settings')), findsOneWidget);
      expect(inPanel(find.text('Log level')), findsOneWidget);
      for (final level in levels) {
        expect(levelSegment(level), findsOneWidget);
      }
      expect(cards, findsNWidgets(3));
      expectPanelWhole(tester, settingsPanel, settingsGlass());
      expectInfo('Version', appVersion.split('+').first);
      expect(inPanel(find.textContaining('+')), findsNothing);
      expectInfo('Log file', logNames().single);
      expectInfo('Folder', shownFolder);
      expect(inPanel(find.textContaining(localAppData)), findsNothing);
      expectInfo('Size', '0.1 MB of 50 MB');
      expect(inPanel(openFolderButton), findsOneWidget);
      expect(find.text(cannotWrite), findsNothing);
      expect(find.textContaining('Console'), findsNothing);
    }, variant: windows);

    for (final size in const [
      Size(350, 470),
      Size(540, 470),
      Size(1280, 720),
    ]) {
      for (final failed in [false, true]) {
        testWidgets('is whole without scrolling at ${size.width.toInt()}x'
            '${size.height.toInt()}'
            '${failed ? ', over the error notice' : ''}, with every level '
            'picked', (tester) async {
          await openApp(tester, size: size);
          if (failed) {
            status = 429;
            await tapAndSettle(tester, refresh);
          }
          await openPanel(tester);

          for (final level in levels) {
            await pick(tester, level);
            expectPanelWhole(tester, settingsPanel, settingsGlass());
            expect(openFolderButton.hitTestable(), findsOneWidget);
          }
        }, variant: windows);
      }

      testWidgets('is whole without scrolling at ${size.width.toInt()}x'
          '${size.height.toInt()} when the log cannot be written', (
        tester,
      ) async {
        disk.file(logFolder).createSync(recursive: true);
        status = 429;
        await openApp(tester, size: size);

        await openPanel(tester);

        expect(inPanel(find.text(cannotWrite)), findsOneWidget);
        expectPanelWhole(tester, settingsPanel, settingsGlass());
        expectInWindow(
          tester,
          tester.getRect(openFolderButton),
          'Open log folder',
        );
      }, variant: windows);
    }

    testWidgets('scrolls inside itself at large text', (tester) async {
      await openApp(tester, size: const Size(350, 470), textScale: 2);
      await openPanel(tester);
      expect(tester.takeException(), isNull);
      expectInWindow(tester, tester.getRect(settingsGlass()), 'the panel');

      final mouse = TestPointer(9, PointerDeviceKind.mouse)
        ..hover(const Offset(175, 235));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 5000)));
      await settle(tester);

      expect(openFolderButton.hitTestable(), findsOneWidget);
      await tapAndSettle(tester, openFolderButton);
      expect(opened, [logFolder]);
      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    testWidgets('closes with the X button, with Esc and with a click outside', (
      tester,
    ) async {
      await openApp(tester);

      await openPanel(tester);
      await tapAndSettle(tester, closeButton);
      expect(settingsPanel, findsNothing);

      await openPanel(tester);
      await press(tester, LogicalKeyboardKey.escape);
      expect(settingsPanel, findsNothing);

      await openPanel(tester);
      await pick(tester, 'Debug');
      await press(tester, LogicalKeyboardKey.escape);
      expect(settingsPanel, findsNothing);

      await openPanel(tester);
      await tester.tapAt(const Offset(20, 300));
      await settle(tester);
      expect(settingsPanel, findsNothing);
    }, variant: windows);

    testWidgets('stays open when its own glass is clicked', (tester) async {
      await openApp(tester);
      await openPanel(tester);

      await tester.tap(inPanel(find.text('Settings')));
      await tester.tap(inPanel(find.text('Log level')));
      await tester.tapAt(
        tester.getRect(settingsGlass()).topLeft + const Offset(8, 40),
      );
      await settle(tester);

      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    final beneath = <String, Finder>{
      'Refresh': refresh,
      'the currency button': currencyButton,
      'the settings button': gear,
      'Retry': retry,
    };
    for (final MapEntry(key: name, value: target) in beneath.entries) {
      testWidgets('only closes when the click outside lands on $name', (
        tester,
      ) async {
        await openApp(tester);
        if (name == 'Retry') {
          offline = true;
          await tapAndSettle(tester, refresh);
        }
        final spot = tester.getCenter(target);
        await openPanel(tester);
        final sent = requests;

        await tester.tapAt(spot);
        await settle(tester);

        expect(settingsPanel, findsNothing);
        expect(find.byType(CurrencyPanel), findsNothing);
        expect(requests, sent);
      }, variant: windows);
    }

    testWidgets(
      'opens once when the settings button is clicked twice at once',
      (tester) async {
        await openApp(tester);
        final spot = tester.getCenter(gear);

        await tester.tapAt(spot);
        await tester.tapAt(spot);
        await settle(tester);

        expect(settingsPanel, findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
        expect(settingsPanel, findsNothing, reason: 'one Esc did not close it');
      },
      variant: windows,
    );
  });

  group('F16 picking a level in the panel', () {
    testWidgets('fills the chosen segment and says below it what it writes', (
      tester,
    ) async {
      await openApp(tester);
      await openPanel(tester);
      expectLevel(tester, 'Info');

      for (final level in ['Debug', 'Warning', 'Error', 'Off', 'Info']) {
        await pick(tester, level);

        expectLevel(tester, level);
        for (final MapEntry(key: other, value: sentence)
            in fileSentences.entries) {
          expect(
            inPanel(find.text(sentence)),
            other == level ? findsOneWidget : findsNothing,
            reason: 'the sentence of $other with $level chosen',
          );
        }
        expect(
          tester.getTopLeft(find.text(fileSentences[level]!)).dy,
          greaterThanOrEqualTo(tester.getRect(levelSegment(level)).bottom),
        );
        // Away from the segments, so that no hover color is measured.
        final image = await screenshot(tester);
        final fills = {
          for (final name in levels)
            name: fillOf(tester, image, tester.getRect(levelSegment(name))),
        };
        for (final name in levels) {
          if (name == level) continue;
          expect(
            distance(fills[level]!, fills[name]!),
            greaterThan(60),
            reason: '$level does not stand out from $name',
          );
        }
      }
    }, variant: windows);

    testWidgets('takes effect at once, with no confirm and no restart', (
      tester,
    ) async {
      await openApp(tester);
      await openPanel(tester);

      await pick(tester, 'Debug');

      expect(levelChanges(), ['Log level changed from Info to Debug']);
      expect(store()['log_level'], 'debug');
      await closePanel(tester);
      await tapAndSettle(tester, refresh);
      expect(
        fileLines().where((line) => line.contains(' DEBUG GET ')),
        isNotEmpty,
      );
    }, variant: windows);

    testWidgets('Off stops the file and Log file reads None; another level '
        'names the file again', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      final name = logNames().single;
      await pick(tester, 'Debug');

      await pick(tester, 'Off');

      expectInfo('Log file', 'None');
      expect(find.text(cannotWrite), findsNothing);
      expect(fileLines().last, endsWith('Log level changed from Debug to Off'));
      final atOff = logText();
      await closePanel(tester);
      offline = true;
      await tapAndSettle(tester, refresh);
      expect(logText(), atOff);

      await openPanel(tester);
      await pick(tester, 'Info');

      expectInfo('Log file', name);
    }, variant: windows);

    testWidgets('opening at Off creates no file until a level is picked', (
      tester,
    ) async {
      seedLevels(file: 'off', console: 'off');
      await openApp(tester);
      await openPanel(tester);

      expectLevel(tester, 'Off');
      expectInfo('Log file', 'None');
      expectInfo('Size', '0.0 MB of 50 MB');
      expect(find.text(cannotWrite), findsNothing);
      expect(logNames(), isEmpty);

      await pick(tester, 'Info');

      expect(logNames(), hasLength(1));
      expectInfo('Log file', logNames().single);
    }, variant: windows);

    testWidgets('keeps the last of several quick picks', (tester) async {
      await openApp(tester);
      await openPanel(tester);

      for (final level in ['Debug', 'Off', 'Error', 'Warning']) {
        await tester.tap(levelSegment(level));
      }
      await settle(tester);

      expectLevel(tester, 'Warning');
      expect(store()['log_level'], 'warning');
      expect(levelChanges(), [
        'Log level changed from Info to Debug',
        'Log level changed from Debug to Off',
        'Log level changed from Off to Error',
        'Log level changed from Error to Warning',
      ]);
    }, variant: windows);

    for (final level in ['Debug', 'Warning', 'Error', 'Off']) {
      testWidgets('$level is still chosen when the app is opened again', (
        tester,
      ) async {
        await openApp(tester);
        await openPanel(tester);
        await pick(tester, level);
        await closePanel(tester);

        await reopenApp(tester);
        await openPanel(tester);

        expectLevel(tester, level);
        expect(store()['selected_currency'] ?? 'USD', 'USD');
      }, variant: windows);
    }

    for (final (name, content) in const [
      ('not a level', '{"log_level":"loud"}'),
      ('not a string', '{"log_level":3}'),
      ('in a broken file', '{"log_level":"debug",'),
    ]) {
      testWidgets('shows Info when the saved value is $name', (tester) async {
        writeStore(content);
        await openApp(tester);

        await openPanel(tester);

        expectLevel(tester, 'Info');
      }, variant: windows);
    }

    testWidgets('keeps a level that cannot be saved until the app closes, '
        'with no error shown', (tester) async {
      seedLevels(file: 'info');
      faulty = FaultyFileSystem(disk, folder: storeFile)
        ..fault = DiskFault.writeFails;
      await openApp(tester);
      await openPanel(tester);

      await pick(tester, 'Debug');
      await closePanel(tester);
      await openPanel(tester);

      expectLevel(tester, 'Debug');
      expect(notice, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text(cannotWrite), findsNothing);
      expect(tester.takeException(), isNull);
      faulty.fault = DiskFault.none;
      await closePanel(tester);
      await reopenApp(tester);
      await openPanel(tester);
      expectLevel(tester, 'Info');
    }, variant: windows);

    testWidgets('leaves the saved currency and prices alone', (tester) async {
      await openApp(tester);
      await pickCurrency(tester, 'SGD');
      await settle(tester);
      final rates = store()['rates'];

      await openPanel(tester);
      await pick(tester, 'Error');

      expect(store()['selected_currency'], 'SGD');
      expect(store()['rates'], rates);
    }, variant: windows);
  });

  group('F16 information in the Settings panel', () {
    testWidgets('gives the size of all log files in MB of 1024 x 1024 bytes, '
        'worked out each time the panel opens', (tester) async {
      void seed(String name, int bytes) => disk.file('$logFolder\\$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(bytes, 10));
      // 3.2 MB when a MB is 1024 x 1024 bytes, 3.4 when it is a million.
      seed('2026-12-27_080000.log', 3355443 - 1048576);
      seed('2026-12-26_080000.log', 1048576);
      seed('notes.txt', 5 * 1048576);
      await openApp(tester);

      await expectSize(tester, '3.2 MB');

      seed('2026-12-25_080000.log', 2 * 1048576);
      await expectSize(tester, '5.2 MB');
    }, variant: windows);

    testWidgets('names the file written now, also after midnight', (
      tester,
    ) async {
      await openApp(tester);
      clock = DateTime(2026, 12, 29, 0, 0, 5);
      await tapAndSettle(tester, refresh);
      expect(logNames(), hasLength(2));

      await openPanel(tester);

      expectInfo('Log file', logNames().last);
    }, variant: windows);

    testWidgets('opens the panel at once and leaves Size blank while the disk '
        'does not answer', (tester) async {
      await openApp(tester);
      faulty.fault = DiskFault.hangs;

      await openSettings(tester);
      await settle(tester);

      expect(settingsPanel, findsOneWidget);
      expect(inPanel(find.text('Size')), findsOneWidget);
      expect(inPanel(find.textContaining(' MB')), findsNothing);
      expect(inPanel(find.text('Unknown')), findsNothing);
      await pick(tester, 'Debug');
      expectLevel(tester, 'Debug');

      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(inPanel(find.textContaining(' MB')), findsNothing);
      expect(inPanel(find.text('Unknown')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Past the deadline of a write, then the disk comes back.
      await tester.pump(const Duration(seconds: 31));
      faulty.fault = DiskFault.none;
      faulty.releaseHung();
      await settle(tester);
    }, variant: windows);
  });

  group('F16 Open log folder', () {
    testWidgets('asks File Explorer for the real log folder', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      expect(inPanel(find.text('Open log folder')), findsOneWidget);

      await tapAndSettle(tester, openFolderButton);

      expect(opened, [logFolder]);
      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    testWidgets('creates the folder first when there is none', (tester) async {
      seedLevels(file: 'off', console: 'off');
      await openApp(tester);
      await openPanel(tester);
      expect(disk.directory(logFolder).existsSync(), isFalse);

      await tapAndSettle(tester, openFolderButton);

      expect(disk.directory(logFolder).existsSync(), isTrue);
      expect(opened, [logFolder]);
    }, variant: windows);

    testWidgets('shows nothing when File Explorer does not run, and writes one '
        'WARNING without the real path', (tester) async {
      openerError = FileSystemException('explorer did not start', logFolder);
      await openApp(tester);
      await openPanel(tester);

      await tapAndSettle(tester, openFolderButton);

      expect(tester.takeException(), isNull);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(notice, findsNothing);
      expect(find.textContaining('explorer'), findsNothing);
      expect(find.textContaining('Could not'), findsNothing);
      expect(find.text(cannotWrite), findsNothing);
      final warnings = [
        for (final line in fileLines())
          if (line.contains('Could not open the log folder')) line,
      ];
      expect(warnings, hasLength(1));
      expect(
        warnings.single,
        contains(
          ' WARNING Could not open the log folder: FileSystemException: ',
        ),
      );
      expect(warnings.single, contains('explorer did not start'));
      expect(logText(), isNot(contains(localAppData)));
    }, variant: windows);
  });

  group('F16 when the log cannot be written', () {
    Future<void> expectCannotWrite(WidgetTester tester) async {
      expect(inPanel(find.text(cannotWrite)), findsOneWidget);
      expect(
        inPanel(
          find.byWidgetPredicate(
            (widget) => widget is Icon && triangles.contains(widget.icon),
          ),
        ),
        findsOneWidget,
      );
      expectInfo('Log file', 'None');
      expectInfo('Size', 'Unknown');
      expect(
        tester.widget<TextButton>(openFolderButton).onPressed,
        isNull,
        reason: 'Open log folder is not locked',
      );
      await tester.tap(openFolderButton, warnIfMissed: false);
      await settle(tester);
      expect(opened, isEmpty, reason: 'Open log folder is not locked');
      expect(settingsPanel, findsOneWidget);
    }

    testWidgets('because the folder cannot be created, the panel alone says '
        'so', (tester) async {
      disk.file(logFolder).createSync(recursive: true);
      await openApp(tester);
      expect(find.text(cannotWrite), findsNothing);
      expect(notice, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Icon && triangles.contains(widget.icon),
        ),
        findsNothing,
      );

      await openPanel(tester);

      await expectCannotWrite(tester);
      await closePanel(tester);
      expect(find.text(cannotWrite), findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: windows);

    testWidgets('because the last write failed, until a write succeeds', (
      tester,
    ) async {
      await openApp(tester);
      faulty.fault = DiskFault.writeFails;
      await tapAndSettle(tester, refresh);

      await openPanel(tester);
      await expectCannotWrite(tester);
      await closePanel(tester);

      faulty.fault = DiskFault.none;
      await tapAndSettle(tester, refresh);
      await openPanel(tester);

      expect(find.text(cannotWrite), findsNothing);
      expectInfo('Log file', logNames().last);
      expectInfo('Size', '0.1 MB of 50 MB');
      await tapAndSettle(tester, openFolderButton);
      expect(opened, [logFolder]);
    }, variant: windows);
  });

  group('F16 the panel and the price loads', () {
    testWidgets('opening, picking and closing send no request and change no '
        'price, time or error', (tester) async {
      await openApp(tester);
      final shownTime = tester.widget<Text>(label).data;
      offline = true;
      await tapAndSettle(tester, refresh);
      final sent = requests;
      clock = clock.add(const Duration(minutes: 5));

      await openPanel(tester);
      await pick(tester, 'Debug');
      await pick(tester, 'Info');
      await closePanel(tester);
      await shortcut(tester);
      await pick(tester, 'Error');
      await shortcut(tester);

      expect(requests, sent);
      expect(notice, findsOneWidget);
      expect(tester.widget<Text>(label).data, shownTime);
      expect(find.textContaining('99,999,999.99'), findsOneWidget);
    }, variant: windows);

    testWidgets('does not start the 60 seconds again', (tester) async {
      await openApp(tester);
      await tester.pump(const Duration(seconds: 40));

      await openPanel(tester);
      await pick(tester, 'Debug');
      await closePanel(tester);
      await shortcut(tester);
      await shortcut(tester);
      expect(requests, 1);
      await tester.pump(const Duration(seconds: 20));

      expect(requests, 2);
    }, variant: windows);

    testWidgets('stays open while the app refreshes by itself', (tester) async {
      await openApp(tester);
      await openPanel(tester);

      await tester.pump(const Duration(seconds: 60));
      await settle(tester);

      expect(requests, 2);
      expect(settingsPanel, findsOneWidget);

      offline = true;
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);

      expect(requests, 3);
      expect(settingsPanel, findsOneWidget);
      expect(notice, findsNothing);
    }, variant: windows);
  });

  group('F16 keyboard', () {
    for (final (name, key) in const [
      ('Enter', LogicalKeyboardKey.enter),
      ('Space', LogicalKeyboardKey.space),
    ]) {
      testWidgets('Tab reaches the settings button and $name opens the panel', (
        tester,
      ) async {
        await openApp(tester);

        await tabTo(tester, settingsButton);
        await press(tester, key);

        expect(settingsPanel, findsOneWidget);
      }, variant: windows);
    }

    testWidgets('Tab and Shift+Tab stay inside the panel and reach every part '
        'of it', (tester) async {
      await openApp(tester);
      await tabTo(tester, settingsButton);
      await press(tester, LogicalKeyboardKey.enter);
      final parts = {
        'the close button': closeButton,
        'the chosen level': levelSegment('Info'),
        'Open log folder': openFolderButton,
      };

      for (final backwards in [false, true]) {
        final reached = <String>{};
        if (backwards) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        for (var i = 0; i < 12; i++) {
          await press(tester, LogicalKeyboardKey.tab);
          expect(
            focusIsWithin(tester, settingsPanel),
            isTrue,
            reason: 'focus left the panel after ${i + 1} Tabs',
          );
          final spot = focusRect().center;
          for (final MapEntry(key: name, value: part) in parts.entries) {
            if (tester.getRect(part).inflate(4).contains(spot)) {
              reached.add(name);
            }
          }
        }
        if (backwards) {
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        }
        expect(reached, parts.keys.toSet(), reason: 'backwards: $backwards');
      }
    }, variant: windows);

    testWidgets('arrows move between the levels without picking; Enter and '
        'Space pick', (tester) async {
      await openApp(tester);
      await tabTo(tester, settingsButton);
      await press(tester, LogicalKeyboardKey.enter);
      await tabTo(tester, levelSegment('Info'));

      await press(tester, LogicalKeyboardKey.arrowRight);
      expectLevel(tester, 'Info');
      expect(store()['log_level'], isNull);
      expect(levelChanges(), isEmpty);

      await press(tester, LogicalKeyboardKey.enter);
      expectLevel(tester, 'Warning');
      expect(store()['log_level'], 'warning');

      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.space);
      expectLevel(tester, 'Error');

      await press(tester, LogicalKeyboardKey.arrowLeft);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expectLevel(tester, 'Error');
      await press(tester, LogicalKeyboardKey.enter);
      expectLevel(tester, 'Info');
      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    testWidgets('always shows where the focus is', (tester) async {
      await openApp(tester);
      // Moves [move] and checks that what now has the focus looks different
      // from how it looked without it.
      Future<void> expectMarked(Future<void> Function() move) async {
        final before = await screenshot(tester);
        await move();
        final after = await screenshot(tester);
        final rect = focusRect().inflate(4);
        expect(
          listEquals(pixels(tester, before, rect), pixels(tester, after, rect)),
          isFalse,
          reason: 'nothing marks the focus at $rect',
        );
      }

      await expectMarked(() async {
        await tabTo(tester, settingsButton);
        await settle(tester);
      });
      await press(tester, LogicalKeyboardKey.enter);
      // The first stop may hold the focus as soon as the panel opens.
      await press(tester, LogicalKeyboardKey.tab);
      for (var i = 0; i < 4; i++) {
        await expectMarked(() => press(tester, LogicalKeyboardKey.tab));
      }
      await tabTo(tester, levelSegment('Info'));
      for (var i = 0; i < 3; i++) {
        await expectMarked(() => press(tester, LogicalKeyboardKey.arrowRight));
      }
    }, variant: windows);

    final ways = <String, Future<void> Function(WidgetTester)>{
      'Esc': (tester) => press(tester, LogicalKeyboardKey.escape),
      'the X button': (tester) async {
        await tabTo(tester, closeButton);
        await press(tester, LogicalKeyboardKey.enter);
      },
      'a click outside': (tester) async {
        await tester.tapAt(const Offset(20, 300));
        await settle(tester);
      },
    };
    for (final MapEntry(key: name, value: close) in ways.entries) {
      testWidgets('focus is back on the settings button after $name', (
        tester,
      ) async {
        await openApp(tester);
        await tabTo(tester, settingsButton);
        await press(tester, LogicalKeyboardKey.enter);

        await close(tester);
        expect(settingsPanel, findsNothing);
        await press(tester, LogicalKeyboardKey.enter);

        expect(settingsPanel, findsOneWidget);
      }, variant: windows);
    }

    testWidgets('focus goes to the settings button after a panel opened with '
        'the mouse, not back to where it was', (tester) async {
      await openApp(tester);
      await tabTo(tester, refresh);
      await openPanel(tester);

      await press(tester, LogicalKeyboardKey.escape);
      await press(tester, LogicalKeyboardKey.enter);

      expect(settingsPanel, findsOneWidget);
      expect(requests, 1);
    }, variant: windows);
  });

  group('F16 screen reader', () {
    List<SemanticsNode> nodes(WidgetTester tester) {
      final all = <SemanticsNode>[];
      bool visit(SemanticsNode node) {
        all.add(node);
        node.visitChildren(visit);
        return true;
      }

      visit(
        tester
            .binding
            .renderViews
            .single
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!,
      );
      return all;
    }

    bool hasDialog(WidgetTester tester, String title) => nodes(tester).any((n) {
      final data = n.getSemanticsData();
      return data.role == ui.SemanticsRole.dialog && data.label == title;
    });

    SemanticsFinder button(String name) => find.semantics.byPredicate((node) {
      final data = node.getSemanticsData();
      return data.flagsCollection.isButton &&
          (data.label == name || data.tooltip == name);
    }, describeMatch: (_) => 'button $name');

    testWidgets('knows the buttons, the panel, the levels, the chosen one and '
        'the information', (tester) async {
      final semantics = tester.ensureSemantics();
      await openApp(tester);
      expect(button('Settings'), findsOne);

      await openPanel(tester);

      expect(hasDialog(tester, 'Settings'), isTrue);
      expect(button('Close'), findsOne);
      expect(button('Open log folder'), findsOne);
      expect(find.bySemanticsLabel('Log level'), findsWidgets);
      expectChosen(tester, 'Info');
      for (final row in [
        'Version, ${appVersion.split('+').first}',
        'Log file, ${logNames().single}',
        'Folder, $shownFolder',
        'Size, 0.1 MB of 50 MB',
      ]) {
        expect(find.bySemanticsLabel(row), findsOneWidget);
      }

      await pick(tester, 'Error');

      expectChosen(tester, 'Error');
      semantics.dispose();
    }, variant: windows);

    testWidgets('knows the console panel and its chosen level', (tester) async {
      final semantics = tester.ensureSemantics();
      await openApp(tester);

      await shortcut(tester);

      expect(hasDialog(tester, 'Console log level'), isTrue);
      expect(button('Close'), findsOne);
      expect(find.bySemanticsLabel('Console log level'), findsWidgets);
      expectChosen(tester, 'Info');
      await pick(tester, 'Debug');
      expectChosen(tester, 'Debug');
      semantics.dispose();
    }, variant: windows);
  });

  group('F16 console log level panel', () {
    testWidgets('opens with Ctrl+Shift+L on glass, with five levels and their '
        'sentences, and closes with the same keys', (tester) async {
      await openApp(tester);

      await shortcut(tester);

      expect(consoleLevelPanel, findsOneWidget);
      expect(inConsolePanel(find.text('Console log level')), findsOneWidget);
      expect(consoleGlass(), findsOneWidget);
      expect(find.text('Open log folder'), findsNothing);
      for (final level in levels) {
        await pick(tester, level);
        expectLevel(tester, level);
        for (final MapEntry(key: other, value: sentence)
            in consoleSentences.entries) {
          expect(
            inConsolePanel(find.text(sentence)),
            other == level ? findsOneWidget : findsNothing,
          );
        }
      }

      await shortcut(tester);
      expect(consoleLevelPanel, findsNothing);
    }, variant: windows);

    for (final size in const [
      Size(350, 470),
      Size(540, 470),
      Size(1280, 720),
    ]) {
      for (final failed in [false, true]) {
        testWidgets('is whole at ${size.width.toInt()}x${size.height.toInt()}'
            '${failed ? ' over the error notice' : ''}', (tester) async {
          if (failed) status = 429;
          await openApp(tester, size: size);

          await shortcut(tester);

          for (final level in levels) {
            await pick(tester, level);
            expectPanelWhole(tester, consoleLevelPanel, consoleGlass());
          }
        }, variant: windows);
      }
    }

    testWidgets('closes with the X button, with Esc and with a click outside '
        'that does nothing else', (tester) async {
      await openApp(tester);

      await shortcut(tester);
      await tapAndSettle(tester, closeButton);
      expect(consoleLevelPanel, findsNothing);

      await shortcut(tester);
      await press(tester, LogicalKeyboardKey.escape);
      expect(consoleLevelPanel, findsNothing);

      for (final target in [refresh, currencyButton, gear]) {
        final spot = tester.getCenter(target);
        await shortcut(tester);
        await tester.tapAt(spot);
        await settle(tester);
        expect(consoleLevelPanel, findsNothing);
        expect(settingsPanel, findsNothing);
        expect(find.byType(CurrencyPanel), findsNothing);
        expect(requests, 1);
      }
    }, variant: windows);

    testWidgets('takes the place of the Settings panel', (tester) async {
      await openApp(tester);
      await openPanel(tester);

      await shortcut(tester);

      expect(consoleLevelPanel, findsOneWidget);
      expect(settingsPanel, findsNothing);
      await shortcut(tester);
      expect(consoleLevelPanel, findsNothing);
      expect(settingsPanel, findsNothing);
    }, variant: windows);

    testWidgets('takes the place of the currency panel', (tester) async {
      await openApp(tester);
      await tapAndSettle(tester, currencyButton);
      expect(find.byType(CurrencyPanel), findsOneWidget);

      await shortcut(tester);

      expect(consoleLevelPanel, findsOneWidget);
      expect(find.byType(CurrencyPanel), findsNothing);
    }, variant: windows);

    testWidgets('opens during a load, with an error, and after the focus has '
        'been on other things', (tester) async {
      Future<void> expectToggles() async {
        await shortcut(tester);
        expect(consoleLevelPanel, findsOneWidget);
        await shortcut(tester);
        expect(consoleLevelPanel, findsNothing);
      }

      gate = Completer<void>();
      offline = true;
      await openApp(tester);
      await expectToggles();

      gate!.complete();
      gate = null;
      await settle(tester);
      expect(notice, findsOneWidget);
      await expectToggles();

      offline = false;
      await tapAndSettle(tester, retry);
      await expectToggles();

      await tapAndSettle(tester, refresh);
      await expectToggles();

      await openPanel(tester);
      await closePanel(tester);
      await expectToggles();

      await tapAndSettle(tester, currencyButton);
      await press(tester, LogicalKeyboardKey.escape);
      await expectToggles();
    }, variant: windows);

    testWidgets('a pick takes effect at once, logs a state change and no level '
        'change', (tester) async {
      await openApp(tester);
      await shortcut(tester);

      await pick(tester, 'Debug');
      await shortcut(tester);
      await tapAndSettle(tester, refresh);

      expect(
        consoleLines().where((line) => line.contains(' DEBUG GET ')),
        isNotEmpty,
      );
      expect(fileLines().where((line) => line.contains(' DEBUG ')), isEmpty);
      expect(levelChanges(), isEmpty);
      expect(
        fileLines().where(
          (line) => line.endsWith('State changed to SettingsState'),
        ),
        isNotEmpty,
      );
      expect(store()['console_log_level'], 'debug');
      expect(store()['log_level'], isNull);
    }, variant: windows);

    testWidgets('keeps its own level across a restart, apart from the file', (
      tester,
    ) async {
      await openApp(tester);
      await shortcut(tester);
      await pick(tester, 'Error');
      await shortcut(tester);

      await reopenApp(tester);
      await shortcut(tester);
      expectLevel(tester, 'Error');
      await shortcut(tester);
      await openPanel(tester);

      expectLevel(tester, 'Info');
    }, variant: windows);
  });

  group('F16 release build', () {
    testWidgets('Ctrl+Shift+L does nothing, and nothing in the screen or in '
        'Settings speaks of the console', (tester) async {
      await startAsRelease();
      await openApp(tester);

      await shortcut(tester);

      expect(consoleLevelPanel, findsNothing);
      expect(find.textContaining('Console'), findsNothing);
      expect(find.byType(BackdropFilter), findsOneWidget);
      await openPanel(tester);
      expect(find.textContaining('Console'), findsNothing);
      await shortcut(tester);
      expect(consoleLevelPanel, findsNothing);
      expect(settingsPanel, findsOneWidget);
    }, variant: windows);

    testWidgets('has the same Settings panel, working', (tester) async {
      await startAsRelease();
      await openApp(tester);
      await openPanel(tester);

      await pick(tester, 'Debug');

      expectLevel(tester, 'Debug');
      expectInfo('Log file', logNames().single);
      expectInfo('Version', appVersion.split('+').first);
      await tapAndSettle(tester, openFolderButton);
      expect(opened, [logFolder]);
      expect(console, isEmpty);
    }, variant: windows);
  });

  group('F15 state changes of the Settings panel', () {
    testWidgets('are written as INFO with the name of the state and the place '
        'in the code', (tester) async {
      await openApp(tester);
      await openPanel(tester);

      await pick(tester, 'Debug');

      final lines = const LineSplitter()
          .convert(logText())
          .where((line) => line.endsWith('State changed to SettingsState'))
          .toList();
      expect(lines, isNotEmpty);
      for (final line in lines) {
        expect(
          line,
          matches(r' INFO \[settings_cubit\.dart:\d+ SettingsCubit\.\S+\] '),
        );
      }
    }, variant: windows);
  });
}
