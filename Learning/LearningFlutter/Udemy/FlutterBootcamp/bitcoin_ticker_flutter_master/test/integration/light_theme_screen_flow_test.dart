import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_button.dart';
import 'package:bitcoin_ticker/injection_container.dart';
import 'package:bitcoin_ticker/main.dart';
import 'package:file/file.dart' show FileSystem;
import 'package:file/memory.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/currency_panel.dart';
import '../helpers/price_card.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';
import '../helpers/windows_theme.dart';

/// The light theme of F14 on the price screen, from the user's side: every
/// colour painted is Alucard and every text is readable, in every state, also
/// on glass with the darkest possible thing behind it. Real DI graph from
/// `init()`, only `http.Client` and `FileSystem` are replaced.
void main() {
  // The Alucard Classic table of F14, copied from the requirement on purpose.
  const palette = [
    Color(0xFFFFFBEB),
    Color(0xFFEFEDDC),
    Color(0xFFECE9DF),
    Color(0xFFDEDCCF),
    Color(0xFFCECCC0),
    Color(0xFFBCBAB3),
    Color(0xFFCFCFDE),
    Color(0xFF1F1F1F),
    Color(0xFF6C664B),
    Color(0xFF644AC9),
    Color(0xFFA3144D),
    Color(0xFF036A96),
    Color(0xFF14710A),
    Color(0xFFA34D14),
    Color(0xFF846E15),
    Color(0xFFCB3A2A),
  ];
  // A mix of three of them, so the check of two cannot see it.
  const mixOfThree = Color(0xFF992536);
  const darkest = Color(0xFF1F1F1F);
  const sizes = [Size(1280, 720), Size(700, 600), Size(350, 470)];
  const symbols = {'₿', 'Ξ', 'Ł'};

  late bool offline;
  // While set, requests wait for it.
  Completer<void>? gate;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  setUp(() async {
    offline = false;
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
          '{"bitcoin":{"$currency":46942.5},'
          '"ethereum":{"$currency":1466},"litecoin":{"$currency":39.36}}',
          200,
        );
      }),
    );
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final refresh = find.widgetWithIcon(IconButton, Icons.refresh);
  final retry = find.widgetWithText(TextButton, 'Retry');
  final label = find.textContaining('Prices from');
  final triangle = find.byIcon(Icons.warning_amber_rounded);

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Runs [body] with shadows drawn as the app draws them, not as the flat
  /// shapes of the test framework.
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

  double contrast(Color a, Color b) {
    final x = a.computeLuminance();
    final y = b.computeLuminance();
    return (max(x, y) + 0.05) / (min(x, y) + 0.05);
  }

  /// Whether [color], ignoring its opacity, is a colour of the table or a mix
  /// of two of them.
  bool fromPalette(Color color) {
    final c = [color.r, color.g, color.b];
    bool near(List<double> other) =>
        [0, 1, 2].every((i) => (other[i] - c[i]).abs() <= 2 / 255);
    if (near([mixOfThree.r, mixOfThree.g, mixOfThree.b])) return true;
    for (final a in palette) {
      for (final b in palette) {
        final from = [a.r, a.g, a.b];
        final d = [b.r - a.r, b.g - a.g, b.b - a.b];
        var dot = 0.0;
        var length = 0.0;
        for (var i = 0; i < 3; i++) {
          dot += (c[i] - from[i]) * d[i];
          length += d[i] * d[i];
        }
        final t = length == 0 ? 0.0 : (dot / length).clamp(0.0, 1.0);
        if (near([for (var i = 0; i < 3; i++) from[i] + t * d[i]])) {
          return true;
        }
      }
    }
    return false;
  }

  /// The colours of the text spans drawn by [paragraph].
  Set<Color> textColors(RenderParagraph paragraph) {
    final colors = <Color>{};
    void visit(InlineSpan span, Color? inherited) {
      final color = span.style?.color ?? inherited;
      if (span is TextSpan) {
        if (span.text != null) colors.add(color!);
        for (final child in span.children ?? const <InlineSpan>[]) {
          visit(child, color);
        }
      }
    }

    visit(paragraph.text, null);
    return colors;
  }

  InlineSpan hidden(InlineSpan span) {
    final text = span as TextSpan;
    return TextSpan(
      text: text.text,
      style: (text.style ?? const TextStyle()).copyWith(
        color: const Color(0x00000000),
      ),
      children: text.children?.map(hidden).toList(),
    );
  }

  /// Fails unless every colour painted (fills, lines, shadows, text and icons)
  /// comes from the table.
  void expectOnlyAlucardColors(WidgetTester tester) {
    final canvas = TestRecordingCanvas();
    TestRecordingPaintingContext(
      canvas,
    ).paintChild(tester.binding.renderViews.single.child!, Offset.zero);
    final painted = <Color>{};
    for (final recorded in canvas.invocations) {
      for (final argument in recorded.invocation.positionalArguments) {
        if (argument is Paint && argument.shader == null) {
          painted.add(argument.color);
        }
      }
    }
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    )) {
      painted.addAll(textColors(paragraph));
    }
    expect(painted.length, greaterThan(3), reason: 'nothing was recorded');
    expect([
      for (final color in painted)
        if (color.a > 0 && !fromPalette(color)) color,
    ], isEmpty);
  }

  /// The words the user can read and use now: not icons, not the decorative
  /// coin symbols, nothing covered, nothing of a locked button.
  List<RenderParagraph> words(WidgetTester tester) {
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
    return [
      for (final paragraph
          in tester
              .renderObjectList<RenderParagraph>(
                find.byType(RichText).hitTestable(),
              )
              .toSet())
        if (!locked.contains(paragraph) &&
            !symbols.contains(paragraph.text.toPlainText()) &&
            paragraph.text.style?.fontFamily != 'MaterialIcons')
          paragraph,
    ];
  }

  /// Fails unless [paragraph], its letters lying at [rects] of [pixels], has
  /// 4.5:1 or more with every pixel there.
  void expectContrast(
    RenderParagraph paragraph,
    List<Rect> rects,
    ByteData pixels,
    int width,
    String where,
  ) {
    final text = paragraph.text.toPlainText();
    final behind = <int>{};
    for (final rect in rects) {
      for (var y = rect.top.ceil(); y < rect.bottom.floor(); y++) {
        for (var x = rect.left.ceil(); x < rect.right.floor(); x++) {
          behind.add(pixels.getUint32((y * width + x) * 4));
        }
      }
    }
    expect(behind, isNotEmpty, reason: '"$text" is off the screen');
    for (final color in textColors(paragraph)) {
      for (final rgba in behind) {
        final background = Color(0xFF000000 | (rgba >> 8));
        expect(
          contrast(Color.alphaBlend(color, background), background),
          greaterThanOrEqualTo(4.5),
          reason: '"$text" $color on $background $where',
        );
      }
    }
  }

  /// Where the letters of [paragraph] are, not its whole box: a box stretched
  /// by its parent reaches far past the last letter.
  List<Rect> lettersIn(
    RenderParagraph paragraph,
    RenderObject? ancestor,
    Size bounds,
  ) => [
    for (final box in paragraph.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: paragraph.text.toPlainText().length,
      ),
    ))
      MatrixUtils.transformRect(
        paragraph.getTransformTo(ancestor),
        box.toRect(),
      ).intersect(Offset.zero & bounds),
  ];

  /// Checks every word against what is behind it on the screen, and every word
  /// on glass against the glass laid over solid `#1F1F1F`. Returns the words
  /// checked, and those of them that are on glass. [onScreen] is `false` while
  /// a tooltip may lie on top of other words.
  Future<({Set<String> all, Set<String> onGlass})> expectReadable(
    WidgetTester tester, {
    bool onScreen = true,
    List<RenderParagraph>? only,
  }) async {
    final paragraphs = only ?? words(tester);
    final originals = [for (final p in paragraphs) p.text];
    for (final paragraph in paragraphs) {
      paragraph.text = hidden(paragraph.text);
    }
    await tester.pump();

    final size = tester.view.physicalSize;
    final view = tester.binding.renderViews.single;
    final glasses = [
      for (final filter in tester.renderObjectList<RenderBackdropFilter>(
        find.byType(BackdropFilter),
      ))
        filter.child!,
    ];
    late final ByteData screen;
    final onDarkest = <ByteData>[];
    await tester.runAsync(() async {
      final image = await (view.debugLayer! as OffsetLayer).toImage(
        Offset.zero & size,
      );
      screen = (await image.toByteData())!;
      image.dispose();
      for (final glass in glasses) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawRect(Offset.zero & glass.size, Paint()..color = darkest);
        TestRecordingPaintingContext(canvas).paintChild(glass, Offset.zero);
        final picture = recorder.endRecording();
        final alone = await picture.toImage(
          glass.size.width.ceil(),
          glass.size.height.ceil(),
        );
        onDarkest.add((await alone.toByteData())!);
        alone.dispose();
        picture.dispose();
      }
    });
    for (var i = 0; i < paragraphs.length; i++) {
      paragraphs[i].text = originals[i];
    }
    await tester.pump();

    final all = <String>{};
    final onGlass = <String>{};
    for (final paragraph in paragraphs) {
      final text = paragraph.text.toPlainText().replaceAll('\n', ' ');
      if (onScreen) {
        expectContrast(
          paragraph,
          lettersIn(paragraph, null, size),
          screen,
          size.width.toInt(),
          'on the screen',
        );
      }
      all.add(text);
      for (var i = 0; i < glasses.length; i++) {
        RenderObject? parent = paragraph.parent;
        while (parent != null && parent != glasses[i]) {
          parent = parent.parent;
        }
        if (parent == null) continue;
        expectContrast(
          paragraph,
          lettersIn(paragraph, glasses[i], glasses[i].size),
          onDarkest[i],
          glasses[i].size.width.ceil(),
          'on glass over $darkest',
        );
        onGlass.add(text);
      }
    }
    return (all: all, onGlass: onGlass);
  }

  Future<({Set<String> all, Set<String> onGlass})> expectLightScreen(
    WidgetTester tester, {
    bool onScreen = true,
  }) async {
    expect(tester.takeException(), isNull);
    expectOnlyAlucardColors(tester);
    final checked = await expectReadable(tester, onScreen: onScreen);
    expect(checked.all, isNot(isEmpty));
    return checked;
  }

  Color labelColor(WidgetTester tester) => textColors(
    tester.renderObject<RenderParagraph>(
      find.descendant(of: label, matching: find.byType(RichText)),
    ),
  ).single;

  Matcher hasTimeLabel() => contains(startsWith('Prices from'));

  group('F14 light theme colours and contrast', () {
    for (final size in sizes) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('are Alucard and readable at $at while opening, loaded, '
          'reloading, showing old prices and after an error', (tester) async {
        await withRealShadows(() async {
          gate = Completer<void>();
          await openApp(tester, size);
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          expect(find.text('?'), findsNWidgets(3));
          var checked = await expectLightScreen(tester);
          expect(checked.all, containsAll(['Bitcoin', 'BTC', '?', 'LTC']));

          gate!.complete();
          gate = null;
          await settle(tester);
          expect(priceCard('BTC', '46,942.50', 'USD'), findsOneWidget);
          checked = await expectLightScreen(tester);
          expect(checked.all, containsAll(['46,942.50', 'Ethereum']));
          expect(checked.onGlass, hasTimeLabel());
          expect(checked.onGlass, contains('USD'));
          expect(triangle, findsNothing);
          final normal = labelColor(tester);

          gate = Completer<void>();
          await tester.tap(refresh);
          await settle(tester);
          expect(find.byType(LinearProgressIndicator), findsOneWidget);
          checked = await expectLightScreen(tester);
          expect(checked.onGlass, hasTimeLabel());
          gate!.complete();
          gate = null;
          await settle(tester);

          // The automatic refresh fails: old prices, no message (F8).
          offline = true;
          await tester.pump(const Duration(seconds: 61));
          await settle(tester);
          expect(find.byType(ErrorNotice), findsNothing);
          expect(triangle, findsOneWidget);
          expect(labelColor(tester), isNot(normal));
          checked = await expectLightScreen(tester);
          expect(checked.onGlass, hasTimeLabel());

          gate = Completer<void>();
          await tester.tap(refresh);
          await settle(tester);
          await expectLightScreen(tester);
          gate!.complete();
          gate = null;
          await settle(tester);
          expect(find.byType(ErrorNotice), findsOneWidget);
          checked = await expectLightScreen(tester);
          expect(
            checked.onGlass,
            containsAll(['No internet connection', 'Retry', 'USD']),
          );
          expect(checked.onGlass, hasTimeLabel());
        });
      }, variant: windows);

      testWidgets('are Alucard and readable at $at with no data and an error, '
          'also with the currency panel open', (tester) async {
        await withRealShadows(() async {
          offline = true;
          await openApp(tester, size);
          expect(find.byType(ErrorNotice), findsOneWidget);
          expect(find.text('?'), findsNWidgets(3));
          final checked = await expectLightScreen(tester);
          expect(
            checked.onGlass,
            containsAll(['No internet connection', 'Retry', 'USD']),
          );

          await tester.tap(currencyButton);
          await settle(tester);
          expect(find.byType(CurrencyPanel), findsOneWidget);
          final open = await expectLightScreen(tester);
          expect(open.onGlass, containsAll(currenciesList));
        });
      }, variant: windows);

      testWidgets('are Alucard and readable at $at in the open currency panel, '
          'also under the mouse and the keyboard focus', (tester) async {
        await withRealShadows(() async {
          await openApp(tester, size);
          await tester.tap(currencyButton);
          await settle(tester);
          var checked = await expectLightScreen(tester);
          expect(checked.onGlass, containsAll(currenciesList));

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await settle(tester);
          await expectLightScreen(tester);

          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);
          // The tile in use, then one that is not.
          for (final code in ['USD', 'EUR']) {
            await mouse.moveTo(tester.getCenter(currencyTile(code)));
            await settle(tester);
            checked = await expectLightScreen(tester);
            expect(checked.onGlass, contains(code));
          }
        });
      }, variant: windows);

      testWidgets('are Alucard and readable at $at with Settings and then the '
          'console panel open', (tester) async {
        await withRealShadows(() async {
          await openApp(tester, size);
          await openSettings(tester);
          await settle(tester);
          var checked = await expectLightScreen(tester);
          expect(checked.onGlass, containsAll(['Log level', 'Version']));

          await pressConsoleShortcut(tester);
          await settle(tester);
          checked = await expectLightScreen(tester);
          expect(checked.onGlass, contains('Console log level'));
        });
      }, variant: windows);

      testWidgets('are Alucard and readable at $at under the mouse on the '
          'buttons and in their tooltips', (tester) async {
        await withRealShadows(() async {
          await openApp(tester, size);
          offline = true;
          await tester.tap(refresh);
          await settle(tester);
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);

          for (final (target, tooltip) in [
            (retry, null),
            (currencyButton, null),
            (refresh, 'Refresh'),
            (find.byType(SettingsButton), 'Settings'),
          ]) {
            await mouse.moveTo(tester.getCenter(target));
            await tester.pump(const Duration(seconds: 2));
            await settle(tester);
            await expectLightScreen(tester, onScreen: false);
            if (tooltip == null) continue;
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.text(tooltip),
                matching: find.byType(RichText),
              ),
            );
            final checked = await expectReadable(tester, only: [paragraph]);
            expect(checked.all, {tooltip});
          }
        });
      }, variant: windows);
    }
  });
}
