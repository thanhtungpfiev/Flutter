import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';
import '../helpers/windows_theme.dart';

/// F18 (dim behind the two settings panels) from the user's side: real DI
/// graph from `init()`, only `http.Client` and `FileSystem` are replaced. What
/// the screen shows is read from its pixels.
void main() {
  const scrim = Color(0x99191A21);
  const muted = Color(0xFFCECFCC);
  const foreground = Color(0xFFF8F8F2);
  const levels = ['Debug', 'Info', 'Warning', 'Error', 'Off'];
  const sentences = {
    'Debug': 'Everything, including requests and file access',
    'Info': 'App start, price loads and all problems',
    'Warning': 'Problems the app recovered from, and errors',
    'Error': 'Only failures',
    'Off': 'Nothing is written to the log',
  };
  const sizes = [Size(350, 470), Size(540, 470), Size(1280, 720)];

  late bool offline;
  late int status;
  // While set, requests wait for it.
  Completer<void>? gate;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  setUp(() async {
    offline = false;
    status = 200;
    gate = null;
    await init(console: (_) {});
    await sl.unregister<FileSystem>();
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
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
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final refresh = find.widgetWithIcon(IconButton, Icons.refresh);
  final closeButton = find.byTooltip('Close');
  final scrims = find.byWidgetPredicate(
    (widget) => widget is ColoredBox && widget.color == scrim,
    description: 'the layer behind a panel',
  );

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  Future<void> openApp(
    WidgetTester tester, {
    Size size = const Size(1280, 720),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MyApp? app;
    setWindowsTheme(tester, Brightness.dark);
    unawaited(createApp().then((value) => app = value));
    await settle(tester);
    expect(app, isNotNull, reason: 'the app did not open');
    await tester.pumpWidget(app!);
    await settle(tester);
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

  Rect glassOf(WidgetTester tester, Finder panel) => tester.getRect(
    find.descendant(of: panel, matching: find.byType(BackdropFilter)),
  );

  /// Where the shadow of glass at [glass] reaches: 60 around it, moved down
  /// by the 18 of its offset.
  Rect shadowOf(Rect glass) => glass.inflate(60).shift(const Offset(0, 18));

  /// Counts the pixels of [open] outside [glass] that are not those of
  /// [closed] under [layer]. Where the shadow of the glass reaches, a pixel
  /// may be anything between that and the full shadow, `#0F0F14` at 45%.
  /// Pixels in [except] are left out.
  ({int wrong, int dimmed, String? first}) compare(
    WidgetTester tester,
    ByteData closed,
    ByteData open,
    Rect glass, {
    Color layer = const Color(0x00000000),
    Rect except = Rect.zero,
    double tolerance = 0,
  }) {
    const shadowColor = [0x0F, 0x0F, 0x14];
    const shadowAlpha = 0.45;
    final width = tester.view.physicalSize.width.toInt();
    final height = tester.view.physicalSize.height.toInt();
    final shadow = shadowOf(glass);
    final over = [layer.r, layer.g, layer.b];
    var wrong = 0;
    var dimmed = 0;
    String? first;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final spot = Offset(x + 0.5, y + 0.5);
        // A pixel the edge of the glass crosses is partly the panel.
        final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
        if (glass.overlaps(pixel) || except.contains(spot)) continue;
        final at = (y * width + x) * 4;
        for (var channel = 0; channel < 3; channel++) {
          final was = closed.getUint8(at + channel);
          final expected = over[channel] * 255 * layer.a + was * (1 - layer.a);
          final now = open.getUint8(at + channel);
          if (was - now > 40) dimmed++;
          var low = expected - tolerance;
          var high = expected + tolerance;
          if (shadow.contains(spot)) {
            final full =
                expected * (1 - shadowAlpha) +
                shadowColor[channel] * shadowAlpha;
            low = min(expected, full) - 2;
            high = max(expected, full) + 2;
          }
          if (now < low || now > high) {
            wrong++;
            first ??= '($x, $y): $was became $now, not ${expected.round()}';
          }
        }
      }
    }
    return (wrong: wrong, dimmed: dimmed, first: first);
  }

  /// Every pixel of [open] outside the panel at [glass] is that of [closed]
  /// under `#191A21` at 60%; only the shadow of the panel may darken it more.
  void expectDimmed(
    WidgetTester tester,
    ByteData closed,
    ByteData open,
    Rect glass,
  ) {
    final result = compare(
      tester,
      closed,
      open,
      glass,
      layer: scrim,
      tolerance: 2,
    );
    expect(result.wrong, 0, reason: 'first wrong pixel ${result.first}');
    expect(result.dimmed, greaterThan(0), reason: 'nothing bright was dimmed');
  }

  /// One layer, over the whole window.
  void expectOneScrim(WidgetTester tester) {
    expect(scrims, findsOneWidget);
    expect(tester.getRect(scrims), Offset.zero & tester.view.physicalSize);
  }

  Color colorOf(WidgetTester tester, String text) => tester
      .renderObject<RenderParagraph>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;

  double contrast(Color a, Color b) {
    final x = a.computeLuminance();
    final y = b.computeLuminance();
    return (max(x, y) + 0.05) / (min(x, y) + 0.05);
  }

  /// The commonest color of [rect] that is not [text]: its fill.
  Color fillOf(WidgetTester tester, ByteData image, Rect rect, Color text) {
    final width = tester.view.physicalSize.width.toInt();
    final counts = <int, int>{};
    for (var y = rect.top.ceil(); y < rect.bottom.floor(); y++) {
      for (var x = rect.left.ceil(); x < rect.right.floor(); x++) {
        final pixel = image.getUint32((y * width + x) * 4);
        if (pixel >> 8 == (text.toARGB32() & 0xFFFFFF)) continue;
        counts.update(pixel, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final rgba = counts.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
    return Color(0xFF000000 | (rgba >> 8));
  }

  final panels = {
    'Settings': (
      finder: settingsPanel,
      open: openSettings,
      offSentence: sentences['Off']!,
    ),
    'Console log level': (
      finder: consoleLevelPanel,
      open: pressConsoleShortcut,
      offSentence: 'Nothing is printed to the console',
    ),
  };

  /// The states of the screen behind a panel, each reached from a fresh start.
  final states = <String, Future<void> Function(WidgetTester, Size)>{
    'prices': (tester, size) => openApp(tester, size: size),
    'no data': (tester, size) async {
      offline = true;
      await openApp(tester, size: size);
      expect(find.byType(ErrorNotice), findsOneWidget);
      expect(find.text('?'), findsNWidgets(3));
    },
    'old prices and an error': (tester, size) async {
      await openApp(tester, size: size);
      status = 429;
      await tester.tap(refresh);
      await settle(tester);
      expect(find.byType(ErrorNotice), findsOneWidget);
    },
    'a running load': (tester, size) async {
      await openApp(tester, size: size);
      gate = Completer<void>();
      await tester.tap(refresh);
      await settle(tester);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    },
  };

  group('F18 the window behind a panel', () {
    for (final MapEntry(key: name, value: panel) in panels.entries) {
      for (final size in sizes) {
        for (final MapEntry(key: state, value: reach) in states.entries) {
          testWidgets('is dimmed behind $name at ${size.width.toInt()}x'
              '${size.height.toInt()} with $state, from the first frame of the '
              'panel to the last', (tester) async {
            await reach(tester, size);
            expect(scrims, findsNothing);
            final closed = await screenshot(tester);

            await panel.open(tester);
            final open = await screenshot(tester);

            expectOneScrim(tester);
            expectDimmed(tester, closed, open, glassOf(tester, panel.finder));

            await tester.tap(closeButton);
            await tester.pump();

            expect(panel.finder, findsNothing);
            expect(scrims, findsNothing);
            // A held request has a timeout running.
            gate?.complete();
            await settle(tester);
          }, variant: windows);
        }
      }

      testWidgets('is bright again in the frame that takes $name away', (
        tester,
      ) async {
        await openApp(tester);
        final before = await screenshot(tester);
        await panel.open(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        final after = await screenshot(tester);

        // The gear gets the focus back, ring and all.
        final gear = tester.getRect(settingsButton).inflate(6);
        final width = tester.view.physicalSize.width.toInt();
        var changed = 0;
        for (var i = 0; i < before.lengthInBytes ~/ 4; i++) {
          if (gear.contains(Offset(i % width + 0.5, i ~/ width + 0.5))) {
            continue;
          }
          if (before.getUint32(i * 4) != after.getUint32(i * 4)) changed++;
        }
        expect(changed, 0);
      }, variant: windows);

      for (final size in const [Size(350, 470), Size(1920, 1080)]) {
        testWidgets('stays dimmed to the edges behind $name when the window '
            'becomes ${size.width.toInt()}x${size.height.toInt()}', (
          tester,
        ) async {
          await openApp(tester);
          await panel.open(tester);

          tester.view.physicalSize = size;
          await settle(tester);
          expectOneScrim(tester);
          final glass = glassOf(tester, panel.finder);
          final open = await screenshot(tester);

          await tester.tap(closeButton);
          await settle(tester);
          expectDimmed(tester, await screenshot(tester), open, glass);
        }, variant: windows);
      }

      testWidgets('stays dimmed behind $name when an error comes and goes', (
        tester,
      ) async {
        await openApp(tester);
        status = 429;
        gate = Completer<void>();
        await tester.tap(refresh);
        await settle(tester);
        await panel.open(tester);

        gate!.complete();
        gate = null;
        await settle(tester);
        expect(find.byType(ErrorNotice), findsOneWidget);
        expectOneScrim(tester);

        // The auto refresh succeeds and takes the error away.
        status = 200;
        await tester.pump(const Duration(seconds: 61));
        await settle(tester);
        expect(find.byType(ErrorNotice), findsNothing);
        expectOneScrim(tester);
      }, variant: windows);
    }

    testWidgets('has one layer, no darker, when the console panel takes the '
        'place of Settings', (tester) async {
      await openApp(tester);
      final closed = await screenshot(tester);
      await openSettings(tester);
      await settle(tester);

      await pressConsoleShortcut(tester);
      final open = await screenshot(tester);

      expect(consoleLevelPanel, findsOneWidget);
      expectOneScrim(tester);
      expectDimmed(tester, closed, open, glassOf(tester, consoleLevelPanel));
    }, variant: windows);

    testWidgets('is dimmed when the console panel takes the place of the '
        'currency panel', (tester) async {
      await openApp(tester);
      await tester.tap(currencyButton);
      await tester.pump();

      await pressConsoleShortcut(tester);

      expect(find.byType(CurrencyPanel), findsNothing);
      expect(consoleLevelPanel, findsOneWidget);
      expectOneScrim(tester);
    }, variant: windows);

    for (final size in sizes) {
      testWidgets('is not dimmed behind the currency panel at '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await openApp(tester, size: size);
        final closed = await screenshot(tester);

        await tester.tap(currencyButton);
        await tester.pump();
        final open = await screenshot(tester);

        expect(scrims, findsNothing);
        final result = compare(
          tester,
          closed,
          open,
          glassOf(tester, find.byType(CurrencyPanel)),
          // The button that opened the panel shows that it was pressed.
          except: tester.getRect(currencyButton),
        );
        expect(result.wrong, 0, reason: 'first wrong pixel ${result.first}');
      }, variant: windows);
    }
  });

  group('F18 inside the panels', () {
    for (final MapEntry(key: name, value: panel) in panels.entries) {
      testWidgets('$name writes the sentence of every level in the color of '
          'that level', (tester) async {
        const colors = {
          'Debug': muted,
          'Info': Color(0xFF50FA7B),
          'Warning': Color(0xFFFFB86C),
          'Error': Color(0xFFFE7674),
          'Off': muted,
        };
        await openApp(tester);
        await panel.open(tester);
        await settle(tester);

        for (final level in levels) {
          await pickLogLevel(tester, level);
          await settle(tester);
          final sentence = level == 'Off'
              ? panel.offSentence
              : sentences[level]!;
          expect(colorOf(tester, sentence), colors[level], reason: level);
        }
        if (name == 'Settings') {
          expect(colorOf(tester, 'Log level'), muted);
          expect(colorOf(tester, 'Version'), muted);
          expect(colorOf(tester, 'None'), foreground);
          expect(
            colorOf(tester, r'%LOCALAPPDATA%\bitcoin_ticker\logs'),
            foreground,
          );
        }
      }, variant: windows);

      for (final size in sizes) {
        testWidgets('$name lies above the layer, its chosen level unfaded, at '
            '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
          await openApp(tester, size: size);
          await panel.open(tester);
          await settle(tester);
          final image = await screenshot(tester);

          // Left of the word, on the solid fill of the segment.
          final segment = tester.getRect(levelSegment('Info'));
          final x = segment.left.ceil() + 4;
          final y = segment.center.dy.floor();
          final at = (y * size.width.toInt() + x) * 4;
          expect(
            image.getUint32(at).toRadixString(16),
            'bd93f9ff',
            reason: 'the pixel at ($x, $y)',
          );
        }, variant: windows);
      }

      for (final size in sizes) {
        testWidgets('$name keeps every text at 4.5:1 or more at '
            '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
          await openApp(tester, size: size);
          await panel.open(tester);
          await settle(tester);
          for (final level in levels) {
            await pickLogLevel(tester, level);
            await settle(tester);
            final image = await screenshot(tester);

            var texts = 0;
            for (final element
                in find
                    .descendant(
                      of: panel.finder,
                      matching: find.byType(RichText),
                    )
                    .evaluate()) {
              final paragraph = element.renderObject! as RenderParagraph;
              final text = paragraph.text.toPlainText();
              // Icons are RichText too.
              if (text.codeUnitAt(0) > 0x7f) continue;
              final color = paragraph.text.style!.color!;
              final rect = tester.getRect(
                find.byElementPredicate((e) => e == element),
              );
              expect(
                contrast(color, fillOf(tester, image, rect, color)),
                greaterThanOrEqualTo(4.5),
                reason: '$text at $level',
              );
              texts++;
            }
            expect(texts, greaterThan(5));
          }
        }, variant: windows);
      }
    }
  });
}
