import 'dart:io' show Platform;
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/faulty_file_system.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';
import '../helpers/windows_theme.dart';

/// F18 in the light theme of F14, from the user's side: the window darkens
/// behind `Settings` and `Console log level`, the sentence of the level has
/// the colour of that level and every text in the panels stays readable. Real
/// DI graph from `init()`, only `http.Client` and `FileSystem` are replaced.
void main() {
  final scrim = const Color(0xFF1F1F1F).withValues(alpha: 0.5);
  const darkest = Color(0xFF1F1F1F);
  const foreground = Color(0xFF1F1F1F);
  const muted = Color(0xFF595440);
  const levels = ['Debug', 'Info', 'Warning', 'Error', 'Off'];
  const sentences = {
    'Debug': 'Everything, including requests and file access',
    'Info': 'App start, price loads and all problems',
    'Warning': 'Problems the app recovered from, and errors',
    'Error': 'Only failures',
    'Off': 'Nothing is written to the log',
  };
  const sentenceColors = {
    'Debug': muted,
    'Info': Color(0xFF175D0F),
    'Warning': Color(0xFF7B3F17),
    'Error': Color(0xFF992536),
    'Off': muted,
  };
  const sizes = [Size(1280, 720), Size(700, 600), Size(350, 470)];

  final logFolder =
      '${Platform.environment['LOCALAPPDATA']}\\bitcoin_ticker\\logs';
  late FaultyFileSystem disk;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  setUp(() async {
    await init(console: (_) {});
    await sl.unregister<FileSystem>();
    disk = FaultyFileSystem(
      MemoryFileSystem(style: FileSystemStyle.windows),
      folder: logFolder,
    );
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(
          '{"bitcoin":{"$currency":99999999.99},'
          '"ethereum":{"$currency":1466},"litecoin":{"$currency":39.36}}',
          200,
        );
      }),
    );
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final scrims = find.byWidgetPredicate(
    (widget) =>
        widget is ColoredBox && widget.color.toARGB32() == scrim.toARGB32(),
    description: 'the layer behind a panel',
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Runs [body] with shadows drawn as the app draws them.
  Future<void> withRealShadows(Future<void> Function() body) async {
    debugDisableShadows = false;
    try {
      await body();
    } finally {
      debugDisableShadows = true;
    }
  }

  Future<void> openApp(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    setWindowsTheme(tester, Brightness.light);
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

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

  Color pixelAt(ByteData image, int width, int x, int y) =>
      Color(0xFF000000 | (image.getUint32((y * width + x) * 4) >> 8));

  double contrast(Color a, Color b) {
    final x = a.computeLuminance();
    final y = b.computeLuminance();
    return (max(x, y) + 0.05) / (min(x, y) + 0.05);
  }

  Color colorOf(WidgetTester tester, String text) => tester
      .renderObject<RenderParagraph>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;

  void expectColor(WidgetTester tester, String text, Color color) => expect(
    colorOf(tester, text).toARGB32(),
    color.toARGB32(),
    reason: '$text is ${colorOf(tester, text)}',
  );

  /// Fails unless every word of [panel] has 4.5:1 or more with its fill, both
  /// on the screen and on the glass laid over solid `#1F1F1F`. A locked button
  /// is not looked at. Returns the words checked. [onScreen] is `false` while a
  /// tooltip may lie on top of some of them.
  Future<Set<String>> expectReadablePanel(
    WidgetTester tester,
    Finder panel, {
    bool onScreen = true,
  }) async {
    Finder inPanel(Finder matching) =>
        find.descendant(of: panel, matching: matching);
    final locked = find
        .descendant(
          of: find.byWidgetPredicate(
            (widget) => widget is ButtonStyleButton && widget.onPressed == null,
          ),
          matching: find.byType(RichText),
        )
        .evaluate()
        .map((element) => element.renderObject)
        .toSet();
    final paragraphs = [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        inPanel(find.byType(RichText)),
      ))
        // Icons are RichText too.
        if (!locked.contains(paragraph) &&
            paragraph.text.style?.fontFamily != 'MaterialIcons')
          paragraph,
    ];
    final originals = [for (final p in paragraphs) p.text];
    for (final paragraph in paragraphs) {
      final span = paragraph.text as TextSpan;
      paragraph.text = TextSpan(
        text: span.text,
        children: span.children,
        style: span.style!.copyWith(color: const Color(0x00000000)),
      );
    }
    await tester.pump();
    final screen = await screenshot(tester);
    final glass = tester
        .renderObject<RenderBackdropFilter>(
          inPanel(find.byType(BackdropFilter)),
        )
        .child!;
    final onDarkest = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawRect(Offset.zero & glass.size, Paint()..color = darkest);
      TestRecordingPaintingContext(canvas).paintChild(glass, Offset.zero);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        glass.size.width.ceil(),
        glass.size.height.ceil(),
      );
      final bytes = await image.toByteData();
      image.dispose();
      picture.dispose();
      return bytes;
    });
    for (var i = 0; i < paragraphs.length; i++) {
      paragraphs[i].text = originals[i];
    }
    await tester.pump();

    final checked = <String>{};
    for (final paragraph in paragraphs) {
      final text = paragraph.text.toPlainText();
      final color = paragraph.text.style!.color!;
      for (final (image, width, ancestor, where) in [
        if (onScreen)
          (screen, tester.view.physicalSize.width.toInt(), null, 'on screen'),
        (onDarkest!, glass.size.width.ceil(), glass, 'over $darkest'),
      ]) {
        // Where the letters are, not the whole box: a box stretched by its
        // parent reaches past the last letter.
        final behind = <Color>{};
        for (final box in paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        )) {
          final rect = MatrixUtils.transformRect(
            paragraph.getTransformTo(ancestor),
            box.toRect(),
          );
          for (var y = rect.top.ceil(); y < rect.bottom.floor(); y++) {
            for (var x = rect.left.ceil(); x < rect.right.floor(); x++) {
              behind.add(pixelAt(image, width, x, y));
            }
          }
        }
        expect(behind, isNotEmpty, reason: '"$text" is off the screen');
        for (final background in behind) {
          expect(
            contrast(Color.alphaBlend(color, background), background),
            greaterThanOrEqualTo(4.5),
            reason: '"$text" $color on $background $where',
          );
        }
      }
      checked.add(text);
    }
    return checked;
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

  group('F18 light theme', () {
    for (final MapEntry(key: name, value: panel) in panels.entries) {
      for (final size in sizes) {
        final at = '${size.width.toInt()}x${size.height.toInt()}';

        testWidgets('darkens the window behind $name at $at, leaving the panel '
            'above the layer', (tester) async {
          await withRealShadows(() async {
            await openApp(tester, size);
            expect(scrims, findsNothing);
            final closed = await screenshot(tester);

            await panel.open(tester);
            await settle(tester);

            expect(scrims, findsOneWidget);
            expect(tester.getRect(scrims), Offset.zero & size);
            final open = await screenshot(tester);
            final width = size.width.toInt();
            // The top left corner, clear of the panel and of its shadow.
            expect(
              pixelAt(open, width, 1, 1).computeLuminance(),
              lessThan(pixelAt(closed, width, 1, 1).computeLuminance() * 0.5),
            );
            // Left of the word, on the solid fill of the chosen segment.
            final segment = tester.getRect(levelSegment('Info'));
            expect(
              pixelAt(
                open,
                width,
                segment.left.ceil() + 4,
                segment.center.dy.floor(),
              ),
              const Color(0xFF644AC9),
            );

            await tester.tap(find.byTooltip('Close'));
            await tester.pump();
            expect(scrims, findsNothing);
          });
        }, variant: windows);

        testWidgets('$name colours the sentence of each level and keeps every '
            'text readable at $at', (tester) async {
          await withRealShadows(() async {
            await openApp(tester, size);
            await panel.open(tester);
            await settle(tester);

            for (final level in levels) {
              await pickLogLevel(tester, level);
              await settle(tester);
              final sentence = level == 'Off'
                  ? panel.offSentence
                  : sentences[level]!;
              expectColor(tester, sentence, sentenceColors[level]!);
              final checked = await expectReadablePanel(tester, panel.finder);
              expect(checked, containsAll([...levels, sentence]));
            }
            if (name == 'Settings') {
              expectColor(tester, 'Log level', muted);
              expectColor(tester, 'Version', muted);
              expectColor(tester, 'None', foreground);
              expectColor(
                tester,
                r'%LOCALAPPDATA%\bitcoin_ticker\logs',
                foreground,
              );
            }
          });
        }, variant: windows);
      }

      testWidgets(
        '$name stays readable with the mouse on each of its controls',
        (tester) async {
          await withRealShadows(() async {
            await openApp(tester, const Size(1280, 720));
            await panel.open(tester);
            await settle(tester);
            final mouse = await tester.createGesture(
              kind: PointerDeviceKind.mouse,
            );
            await mouse.addPointer(location: Offset.zero);
            addTearDown(mouse.removePointer);

            for (final target in [
              levelSegment('Info'),
              levelSegment('Error'),
              find.byTooltip('Close'),
              if (name == 'Settings') openFolderButton,
            ]) {
              await mouse.moveTo(tester.getCenter(target));
              await tester.pump(const Duration(seconds: 2));
              await settle(tester);
              await expectReadablePanel(tester, panel.finder, onScreen: false);
            }
          });
        },
        variant: windows,
      );
    }

    for (final size in sizes) {
      testWidgets('keeps the cannot write warning readable, with its triangle, '
          'at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await withRealShadows(() async {
          disk.fault = DiskFault.writeFails;
          await openApp(tester, size);
          await openSettings(tester);
          await settle(tester);

          expect(
            find.descendant(
              of: settingsPanel,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Icon &&
                    [
                      Icons.warning_rounded,
                      Icons.warning_amber,
                      Icons.warning_amber_rounded,
                      Icons.warning_amber_outlined,
                    ].contains(widget.icon),
              ),
            ),
            findsOneWidget,
          );
          final checked = await expectReadablePanel(tester, settingsPanel);
          expect(
            checked,
            containsAll(['Cannot write to the log folder', 'Unknown', 'None']),
          );
        });
      }, variant: windows);
    }

    testWidgets('has one layer when the console panel takes the place of '
        'Settings', (tester) async {
      await openApp(tester, const Size(1280, 720));
      await openSettings(tester);
      await settle(tester);

      await pressConsoleShortcut(tester);
      await settle(tester);

      expect(consoleLevelPanel, findsOneWidget);
      expect(settingsPanel, findsNothing);
      expect(scrims, findsOneWidget);
    }, variant: windows);

    testWidgets('does not darken the window behind the currency panel', (
      tester,
    ) async {
      await openApp(tester, const Size(1280, 720));
      final closed = await screenshot(tester);

      await tester.tap(currencyButton);
      await settle(tester);

      expect(find.byType(CurrencyPanel), findsOneWidget);
      expect(scrims, findsNothing);
      final open = await screenshot(tester);
      expect(pixelAt(open, 1280, 1, 1), pixelAt(closed, 1280, 1, 1));
    }, variant: windows);
  });
}
