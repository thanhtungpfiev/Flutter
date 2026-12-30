import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/pages/price_screen.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_button.dart';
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
import '../helpers/light_app.dart';
import '../helpers/segoe_ui.dart';
import '../helpers/settings_panel.dart';

/// What the light theme of F14 looks like next to the dark one: the window
/// lighter than the cards, the three coin colours, the same layout and glass,
/// and the app itself still dark. Real DI graph from `init()`, only
/// `http.Client` and `FileSystem` are replaced.
void main() {
  const sizes = [Size(1280, 720), Size(700, 600), Size(350, 470)];

  late bool offline;

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  /// The graph of one start of the app, on an empty disk.
  Future<void> boot() async {
    await init(console: (_) {});
    await sl.unregister<FileSystem>();
    final disk = MemoryFileSystem(style: FileSystemStyle.windows);
    sl.registerLazySingleton<FileSystem>(() => disk);
    // The same times in both themes: the label and the name of the log file.
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => DateTime(2026, 12, 30, 9, 30),
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        if (offline) throw http.ClientException('Failed host lookup');
        final currency = request.url.queryParameters['vs_currencies']!;
        return http.Response(
          '{"bitcoin":{"$currency":99999999.99},'
          '"ethereum":{"$currency":1466},"litecoin":{"$currency":39.36}}',
          200,
        );
      }),
    );
  }

  setUp(() async {
    offline = false;
    await boot();
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final cards = find.byType(CryptoCard);
  final glasses = find.byType(BackdropFilter);

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  void setWindow(WidgetTester tester, Size size) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> openApp(
    WidgetTester tester,
    Size size, {
    Future<MyApp> Function() create = createLightApp,
  }) async {
    setWindow(tester, size);
    await tester.pumpWidget(await create());
    await settle(tester);
  }

  Brightness themeOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(PriceScreen))).brightness;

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

  Color pixelAt(WidgetTester tester, ByteData image, int x, int y) {
    final width = tester.view.physicalSize.width.toInt();
    return Color(0xFF000000 | (image.getUint32((y * width + x) * 4) >> 8));
  }

  /// The commonest colour inside [rect].
  Color fillOf(WidgetTester tester, ByteData image, Rect rect) {
    final counts = <Color, int>{};
    for (var y = rect.top.ceil(); y < rect.bottom.floor(); y += 2) {
      for (var x = rect.left.ceil(); x < rect.right.floor(); x += 2) {
        counts.update(
          pixelAt(tester, image, x, y),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
    }
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  /// Places of the window where only its background is.
  List<Color> windowColors(WidgetTester tester, ByteData image) => [
    pixelAt(tester, image, 2, 2),
    pixelAt(tester, image, 2, (tester.view.physicalSize.height * 0.4).toInt()),
  ];

  /// Every place and text of the screen with its size and font, and the blur
  /// of each pane of glass.
  List<String> layoutOf(WidgetTester tester) {
    String box(Rect r) => [
      r.left,
      r.top,
      r.width,
      r.height,
    ].map((v) => v.toStringAsFixed(2)).join(' ');
    return [
      for (final (name, finder) in [
        ('card', cards),
        ('bar', find.byType(BottomBar)),
        ('gear', find.byType(SettingsButton)),
        ('error', find.byType(ErrorNotice)),
        ('glass', glasses),
      ])
        for (var i = 0; i < finder.evaluate().length; i++)
          '$name ${box(tester.getRect(finder.at(i)))}',
      for (final element in find.byType(RichText).evaluate())
        () {
          final paragraph = element.renderObject! as RenderParagraph;
          final style = paragraph.text.style!;
          return 'text ${paragraph.text.toPlainText()} ${style.fontSize} '
              '${style.fontWeight} ${style.fontFamily} '
              '${box(tester.getRect(find.byElementPredicate((e) => e == element)))}';
        }(),
      for (final filter in tester.widgetList<BackdropFilter>(glasses))
        'blur ${filter.filter}',
    ];
  }

  group('F14 light theme window and cards', () {
    for (final size in sizes) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets('has a window lighter than its cards at $at', (tester) async {
        await openApp(tester, size);
        expect(themeOf(tester), Brightness.light);

        final image = await screenshot(tester);

        for (var i = 0; i < 3; i++) {
          final card = fillOf(tester, image, tester.getRect(cards.at(i)));
          for (final window in windowColors(tester, image)) {
            expect(
              window.computeLuminance(),
              greaterThan(card.computeLuminance()),
              reason: 'window $window against card $card',
            );
          }
        }
      }, variant: windows);

      testWidgets('gives BTC purple, ETH pink and LTC cyan of Alucard at $at', (
        tester,
      ) async {
        await openApp(tester, size);

        for (final (code, color) in const [
          ('BTC', Color(0xFF644AC9)),
          ('ETH', Color(0xFFA3144D)),
          ('LTC', Color(0xFF036A96)),
        ]) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(of: cards, matching: find.text(code)),
              matching: find.byType(RichText),
            ),
          );
          expect(
            paragraph.text.style!.color!.toARGB32(),
            color.toARGB32(),
            reason: code,
          );
        }
      }, variant: windows);
    }
  });

  group('F14 light theme layout and glass', () {
    /// What the user does before looking.
    final situations = <String, Future<void> Function(WidgetTester)>{
      'with prices': (tester) async {},
      'with an error and the currency panel open': (tester) async {
        offline = true;
        await tester.tap(find.widgetWithIcon(IconButton, Icons.refresh));
        await settle(tester);
        await tester.tap(currencyButton);
        await settle(tester);
      },
      'with Settings open': (tester) async {
        await openSettings(tester);
        await settle(tester);
      },
    };

    for (final size in sizes) {
      for (final MapEntry(key: name, value: reach) in situations.entries) {
        testWidgets('lays out as the dark theme does at '
            '${size.width.toInt()}x${size.height.toInt()} $name', (
          tester,
        ) async {
          await openApp(tester, size, create: createApp);
          await reach(tester);
          expect(themeOf(tester), Brightness.dark);
          final dark = layoutOf(tester);

          await tester.pumpWidget(const SizedBox());
          await sl.reset();
          offline = false;
          await boot();
          await openApp(tester, size);
          await reach(tester);

          expect(themeOf(tester), Brightness.light);
          expect(tester.takeException(), isNull);
          expect(layoutOf(tester), dark);
        }, variant: windows);
      }
    }

    /// The fill and the border of each pane of glass on screen.
    List<({Color fill, Color border})> panes(WidgetTester tester) => [
      for (var i = 0; i < glasses.evaluate().length; i++)
        () {
          final decoration =
              (tester.renderObject<RenderBackdropFilter>(glasses.at(i)).child!
                          as RenderDecoratedBox)
                      .decoration
                  as BoxDecoration;
          return (
            fill: decoration.color!,
            border: (decoration.border! as Border).top.color,
          );
        }(),
    ];

    for (final (theme, create, darker) in [
      ('light', createLightApp, true),
      ('dark', createApp, false),
    ]) {
      testWidgets('has see-through glass with a '
          '${darker ? 'dark' : 'light'} border in the $theme theme', (
        tester,
      ) async {
        offline = true;
        await openApp(tester, const Size(1280, 720), create: create);

        Future<void> check(int count) async {
          final found = panes(tester);
          expect(found, hasLength(count));
          for (final pane in found) {
            expect(pane.fill.a, lessThan(1));
            expect(pane.border.a, greaterThan(0));
            final border = pane.border.withValues(alpha: 1);
            final fill = pane.fill.withValues(alpha: 1);
            expect(
              border.computeLuminance(),
              darker
                  ? lessThan(fill.computeLuminance())
                  : greaterThan(fill.computeLuminance()),
              reason: 'border $border on $fill',
            );
          }
        }

        // The bar and the message, then the currency panel too.
        await check(2);
        await tester.tap(currencyButton);
        await settle(tester);
        await check(3);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(tester);
        await openSettings(tester);
        await settle(tester);
        await check(3);
        await pressConsoleShortcut(tester);
        await settle(tester);
        expect(consoleLevelPanel, findsOneWidget);
        await check(3);
      }, variant: windows);
    }
  });

  group('F14 the app still opens dark', () {
    testWidgets('even with Windows in light mode and Light saved', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      var saved = false;
      unawaited(
        sl<SaveThemeChoice>()(ThemeChoice.light).then((_) => saved = true),
      );
      await settle(tester);
      expect(saved, isTrue);

      await openApp(tester, const Size(1280, 720), create: createApp);

      expect(themeOf(tester), Brightness.dark);
      final image = await screenshot(tester);
      final colors = [
        ...windowColors(tester, image),
        for (var i = 0; i < 3; i++)
          fillOf(tester, image, tester.getRect(cards.at(i))),
      ];
      expect(
        colors.map((color) => color.computeLuminance()).reduce(max),
        lessThan(0.1),
        reason: '$colors',
      );
    }, variant: windows);
  });
}
