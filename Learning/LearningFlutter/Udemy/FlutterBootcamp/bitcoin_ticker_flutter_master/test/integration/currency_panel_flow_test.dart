import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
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
import '../helpers/segoe_ui.dart';
import '../helpers/windows_theme.dart';

/// F13 (the currency panel) and F2, F6, F8, F9, F10 as used through it: real DI
/// graph from `init()`, only `http.Client` and `FileSystem` are replaced. What
/// is highlighted or focused is read from the painted pixels, sizes are
/// measured with the machine's Segoe UI.
void main() {
  // The 21 codes of the requirement, copied on purpose.
  const codes = [
    'AUD', 'BRL', 'CAD', 'CNY', 'EUR', 'GBP', 'HKD', //
    'IDR', 'ILS', 'INR', 'JPY', 'MXN', 'NOK', 'NZD', //
    'PLN', 'RON', 'RUB', 'SEK', 'SGD', 'USD', 'ZAR',
  ];
  const foreground = Color(0xFFF8F8F2);
  const offlineMessage = 'No internet connection';

  late FileSystem disk;
  late bool offline;
  // While set, requests wait for it.
  Completer<void>? gate;
  // Every currency the app asked for, in order.
  late List<String> sent;

  /// The app's process starts, on the disk the earlier runs wrote to.
  Future<void> boot() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) async {
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        sent.add(currency);
        await gate?.future;
        if (offline) throw http.ClientException('offline');
        final price = 1000 + codes.indexOf(currency.toUpperCase());
        return http.Response(
          '{"bitcoin":{"$currency":$price},"ethereum":{"$currency":$price},'
          '"litecoin":{"$currency":$price}}',
          200,
        );
      }),
    );
  }

  setUpAll(() async {
    WidgetsApp.debugAllowBannerOverride = false;
    await loadSegoeUi();
  });

  setUp(() async {
    disk = MemoryFileSystem(style: FileSystemStyle.windows);
    offline = false;
    gate = null;
    sent = [];
    await boot();
  });

  tearDown(() => sl.reset());

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  final panel = find.byType(CurrencyPanel);
  final cards = find.byType(CryptoCard);
  final picker = currencyButton;
  final refresh = find.byTooltip('Refresh');
  final progress = find.byType(LinearProgressIndicator);
  final label = find.textContaining('Prices from');

  /// Fixed steps: the progress bar of a running load never settles.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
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
    setWindowsTheme(tester, Brightness.dark);
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

  /// Closes the app and starts it again.
  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await sl.reset();
    await boot();
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

  Future<void> openPanel(WidgetTester tester) async {
    await tester.tap(picker);
    await settle(tester);
    expect(panel, findsOneWidget);
  }

  Future<void> tapCode(WidgetTester tester, String code) async {
    await tester.tap(currencyTile(code), warnIfMissed: false);
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String code) async {
    await openPanel(tester);
    await tapCode(tester, code);
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await settle(tester);
  }

  /// Lets 60 seconds pass with the server not answering, so an auto refresh
  /// (F8) is running when this returns.
  Future<void> startAutoRefresh(WidgetTester tester) async {
    final before = sent.length;
    gate = Completer<void>();
    await tester.pump(const Duration(seconds: 60));
    await settle(tester);
    expect(sent.length, before + 1);
    expect(progress, findsOneWidget);
  }

  Future<void> answer(WidgetTester tester) async {
    gate!.complete();
    gate = null;
    await settle(tester);
  }

  Finder pickerShows(String code) =>
      find.descendant(of: picker, matching: find.text(code));

  void expectCardsIn(String code) => expect(
    find.descendant(of: cards, matching: find.text(code)),
    findsNWidgets(3),
  );

  /// Every text on the cards and the time label: what a dismissal must leave
  /// as it was.
  List<String> onScreen(WidgetTester tester) => [
    for (final element
        in find.descendant(of: cards, matching: find.byType(Text)).evaluate())
      (element.widget as Text).data!,
    tester.widget<Text>(label).data!,
  ];

  /// The glass the open panel is made of.
  Finder panelGlass() => find.ancestor(
    of: currencyTile('AUD'),
    matching: find.byType(BackdropFilter),
  );

  double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
  }

  /// A picture of the window as it is drawn now.
  Future<Color Function(int, int)> picture(WidgetTester tester) async {
    final size = tester.view.physicalSize;
    final view = tester.binding.renderViews.single;
    late final ByteData pixels;
    await tester.runAsync(() async {
      final image = await (view.debugLayer! as OffsetLayer).toImage(
        Offset.zero & size,
      );
      pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
    });
    return (int x, int y) => Color(
      0xFF000000 | (pixels.getUint32((y * size.width.toInt() + x) * 4) >> 8),
    );
  }

  /// How many pixels of [area] changed enough to be seen at a glance.
  int changed(
    Color Function(int, int) before,
    Color Function(int, int) after,
    Rect area,
  ) {
    var count = 0;
    for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
      for (var x = area.left.ceil(); x < area.right.floor(); x++) {
        if (contrast(before(x, y), after(x, y)) >= 3) count++;
      }
    }
    return count;
  }

  /// The code the keyboard stands on, `null` when it is not on one.
  String? focusedCode() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return null;
    final found = <String>{};
    void visit(Element element) {
      if (element.widget case Text(:final data?)) {
        if (codes.contains(data)) found.add(data);
      }
      element.visitChildren(visit);
    }

    visit(context as Element);
    final inPanel =
        context.findAncestorWidgetOfExactType<CurrencyPanel>() != null;
    return inPanel && found.length == 1 ? found.single : null;
  }

  bool onPickerButton() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null ||
        FocusManager.instance.primaryFocus is FocusScopeNode) {
      return false;
    }
    final buttons = picker.evaluate().single;
    var found = identical(context, buttons);
    context.visitAncestorElements((ancestor) {
      found = found || identical(ancestor, buttons);
      return !found;
    });
    void visit(Element element) {
      found = found || identical(element, buttons);
      if (!found) element.visitChildren(visit);
    }

    if (!found) (context as Element).visitChildren(visit);
    return found;
  }

  Future<void> tabToPicker(WidgetTester tester) async {
    for (var i = 0; i < 8 && !onPickerButton(); i++) {
      await press(tester, LogicalKeyboardKey.tab);
    }
    expect(onPickerButton(), isTrue, reason: 'Tab never reaches the button');
  }

  final arrows = {
    LogicalKeyboardKey.arrowLeft: const Offset(-1, 0),
    LogicalKeyboardKey.arrowRight: const Offset(1, 0),
    LogicalKeyboardKey.arrowUp: const Offset(0, -1),
    LogicalKeyboardKey.arrowDown: const Offset(0, 1),
  };

  Offset centreOf(WidgetTester tester, String code) =>
      tester.getCenter(currencyTile(code));

  /// The code right next to [from] in [direction] on the screen, if any.
  String? neighbour(WidgetTester tester, String from, Offset direction) {
    final start = centreOf(tester, from);
    String? best;
    var bestDistance = double.infinity;
    for (final code in codes) {
      final delta = centreOf(tester, code) - start;
      final along = delta.dx * direction.dx + delta.dy * direction.dy;
      final across = delta.dx * direction.dy - delta.dy * direction.dx;
      if (along > 1 && across.abs() < 1 && along < bestDistance) {
        best = code;
        bestDistance = along;
      }
    }
    return best;
  }

  /// Walks with the arrow keys from the focused code to [target].
  Future<void> arrowTo(WidgetTester tester, String target) async {
    for (var i = 0; i < 20 && focusedCode() != target; i++) {
      final delta = centreOf(tester, target) - centreOf(tester, focusedCode()!);
      final vertical = delta.dy.abs() > 1;
      final key = vertical
          ? (delta.dy > 0
                ? LogicalKeyboardKey.arrowDown
                : LogicalKeyboardKey.arrowUp)
          : (delta.dx > 0
                ? LogicalKeyboardKey.arrowRight
                : LogicalKeyboardKey.arrowLeft);
      final before = focusedCode();
      await press(tester, key);
      // A short last row: line up with its only code first.
      if (focusedCode() == before) {
        await press(
          tester,
          delta.dx > 0
              ? LogicalKeyboardKey.arrowRight
              : LogicalKeyboardKey.arrowLeft,
        );
      }
    }
    expect(focusedCode(), target, reason: 'the arrows never get there');
  }

  /// All 21 codes are in the open panel, whole, apart, inside the window and
  /// ready to be picked, with nothing to scroll.
  void expectAllCodes(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(panel, findsOneWidget);
    final window = Offset.zero & tester.view.physicalSize;
    final glass = tester.getRect(panelGlass());
    final barTop = tester.getRect(
      find.ancestor(of: picker, matching: find.byType(BackdropFilter)),
    );
    expect(glass.left, greaterThanOrEqualTo(0));
    expect(glass.right, lessThanOrEqualTo(window.right));
    expect(glass.top, greaterThanOrEqualTo(0));
    expect(
      barTop.top - glass.bottom,
      inInclusiveRange(0, 16),
      reason: 'the panel is not just above the bar',
    );

    final rects = <String, Rect>{};
    for (final code in codes) {
      expect(currencyTile(code), findsOneWidget, reason: code);
      expect(currencyTile(code).hitTestable(), findsOneWidget, reason: code);
      final rect = tester.getRect(currencyTile(code));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: currencyTile(code),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.didExceedMaxLines, isFalse, reason: code);
      expect(
        paragraph.getMaxIntrinsicHeight(paragraph.size.width),
        lessThanOrEqualTo(paragraph.size.height + 0.5),
        reason: '$code is cut or wrapped',
      );
      expect(
        paragraph.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: '$code is wrapped',
      );
      expect(
        glass.inflate(0.5).expandToInclude(rect),
        glass.inflate(0.5),
        reason: '$code leaves the panel',
      );
      for (final other in rects.entries) {
        final shared = rect.intersect(other.value);
        expect(
          shared.width > 0.5 && shared.height > 0.5,
          isFalse,
          reason: '$code over ${other.key}',
        );
      }
      rects[code] = rect;
    }

    for (final element
        in find
            .descendant(of: panel, matching: find.byType(Scrollable))
            .evaluate()) {
      final position =
          ((element as StatefulElement).state as ScrollableState).position;
      expect(position.maxScrollExtent, 0, reason: 'the panel scrolls');
    }
  }

  group('F13 currency panel shows all 21 codes at once', () {
    for (final (size, scale) in const [
      (Size(350, 470), 1.0),
      (Size(350, 470), 1.5),
      (Size(350, 470), 2.25),
      (Size(700, 600), 1.0),
      (Size(1159, 720), 1.0),
      (Size(1280, 720), 1.0),
      (Size(1920, 1080), 1.0),
    ]) {
      testWidgets('just above the bar, without scrolling, at '
          '${size.width.toInt()}x${size.height.toInt()} and text size $scale', (
        tester,
      ) async {
        await openApp(tester, size: size, textScale: scale);

        await openPanel(tester);

        expectAllCodes(tester);
        final first = tester.getRect(currencyTile('AUD'));
        await tester.drag(panel, const Offset(0, -200), warnIfMissed: false);
        await settle(tester);
        if (panel.evaluate().isNotEmpty) {
          expect(tester.getRect(currencyTile('AUD')), first);
        }
      }, variant: windows);
    }

    testWidgets('also above a failed load at 350x470', (tester) async {
      offline = true;
      await openApp(tester, size: const Size(350, 470));
      expect(find.text(offlineMessage), findsOneWidget);

      await openPanel(tester);

      expectAllCodes(tester);
    }, variant: windows);

    testWidgets('and follows the window when it is resized while open', (
      tester,
    ) async {
      await openApp(tester);
      await openPanel(tester);

      for (final size in const [Size(350, 470), Size(1920, 1080)]) {
        tester.view.physicalSize = size;
        await settle(tester);
        expectAllCodes(tester);
      }
    }, variant: windows);

    testWidgets('each of which can be picked at 350x470, loading that currency '
        'once (F2)', (tester) async {
      await openApp(tester, size: const Size(350, 470));

      for (final code in codes) {
        sent.clear();

        await pick(tester, code);

        expect(panel, findsNothing, reason: code);
        expect(sent, [code.toLowerCase()]);
        expect(pickerShows(code), findsOneWidget);
        expectCardsIn(code);
      }
    }, variant: windows);
  });

  group('F13 currency panel highlights the currency in use', () {
    /// The code whose tile is painted unlike all the others.
    Future<String> highlighted(WidgetTester tester) async {
      final pixel = await picture(tester);
      final fills = {
        for (final code in codes)
          code: pixel(
            tester.getCenter(currencyTile(code)).dx.round(),
            (tester.getRect(currencyTile(code)).top - 4).round(),
          ),
      };
      double distance(Color a, Color b) =>
          (a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs();
      final apart = {
        for (final code in codes)
          code: codes
              .where((other) => other != code)
              .map((other) => distance(fills[code]!, fills[other]!))
              .reduce(min),
      };
      final odd = codes.where((code) => apart[code]! > 0.6).toList();
      expect(odd, hasLength(1), reason: 'tinted tiles: $odd');
      return odd.single;
    }

    for (final size in const [Size(1280, 720), Size(350, 470)]) {
      testWidgets('and moves the highlight with each pick at '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await openApp(tester, size: size);
        await openPanel(tester);
        expect(await highlighted(tester), 'USD');

        for (final code in const ['AUD', 'ZAR', 'JPY']) {
          await tapCode(tester, code);
          await openPanel(tester);
          expect(await highlighted(tester), code);
        }
      }, variant: windows);
    }

    testWidgets('also the one remembered from the last run (F6)', (
      tester,
    ) async {
      await openApp(tester);
      await pick(tester, 'GBP');

      await reopenApp(tester);
      await openPanel(tester);

      expect(await highlighted(tester), 'GBP');
    }, variant: windows);

    testWidgets('which is USD when the saved file is damaged (F6)', (
      tester,
    ) async {
      await openApp(tester);
      await pick(tester, 'GBP');
      for (final file
          in disk.directory(r'C:\').listSync(recursive: true).toList()) {
        if (file.path.endsWith('.json')) {
          disk.file(file.path).writeAsStringSync('{"selected_currency":');
        }
      }

      await reopenApp(tester);
      await openPanel(tester);

      expect(await highlighted(tester), 'USD');
    }, variant: windows);
  });

  final dismissals = <String, Future<void> Function(WidgetTester)>{
    'clicks on a price card': (tester) => tester.tapAt(const Offset(40, 40)),
    'clicks beside the panel': (tester) =>
        tester.tapAt(Offset(2, tester.getCenter(currencyTile('AUD')).dy)),
    'clicks Refresh': (tester) => tester.tap(refresh, warnIfMissed: false),
    'clicks the time on the bar': (tester) =>
        tester.tap(label, warnIfMissed: false),
    'clicks the currency button again': (tester) =>
        tester.tap(picker, warnIfMissed: false),
    'presses Esc': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
  };

  group('F13 currency panel closes without changing anything', () {
    for (final MapEntry(key: way, value: dismiss) in dismissals.entries) {
      testWidgets('when the user $way', (tester) async {
        await openApp(tester);
        await pick(tester, 'GBP');
        final shown = onScreen(tester);
        sent.clear();
        await openPanel(tester);

        await dismiss(tester);
        await settle(tester);
        await tester.pump(const Duration(seconds: 5));

        expect(panel, findsNothing);
        expect(sent, isEmpty);
        expect(progress, findsNothing);
        expect(pickerShows('GBP'), findsOneWidget);
        expect(onScreen(tester), shown);

        await reopenApp(tester);
        expect(pickerShows('GBP'), findsOneWidget);
      }, variant: windows);

      testWidgets('when the user $way while an auto refresh runs', (
        tester,
      ) async {
        await openApp(tester);
        await openPanel(tester);
        await startAutoRefresh(tester);
        expect(panel, findsOneWidget);
        sent.clear();

        await dismiss(tester);
        await settle(tester);

        expect(panel, findsNothing);
        expect(sent, isEmpty);
        await answer(tester);
        expect(sent, isEmpty);
        expect(pickerShows('USD'), findsOneWidget);
        expectCardsIn('USD');
      }, variant: windows);
    }
  });

  group('F9 F10 one load at a time from the panel', () {
    testWidgets('takes only the first of two codes tapped before the screen '
        'updates', (tester) async {
      await openApp(tester);
      await openPanel(tester);
      sent.clear();
      gate = Completer<void>();

      await tester.tap(currencyTile('JPY'));
      await tester.tap(currencyTile('EUR'), warnIfMissed: false);
      await settle(tester);

      expect(sent, ['jpy']);
      await answer(tester);
      expect(sent, ['jpy']);
      expect(pickerShows('JPY'), findsOneWidget);
      expectCardsIn('JPY');
    }, variant: windows);

    /// How bright the brightest pixel of the text [code] is.
    Future<double> brightness(WidgetTester tester, String code) async {
      final pixel = await picture(tester);
      final area = tester.getRect(currencyTile(code));
      var brightest = 0.0;
      for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
        for (var x = area.left.ceil(); x < area.right.floor(); x++) {
          brightest = max(brightest, pixel(x, y).computeLuminance());
        }
      }
      return brightest;
    }

    testWidgets('stays open with its codes greyed while an auto refresh runs, '
        'picks nothing by mouse or keyboard, and picks again once it ends', (
      tester,
    ) async {
      await openApp(tester);
      await tabToPicker(tester);
      await press(tester, LogicalKeyboardKey.enter);
      expect(panel, findsOneWidget);
      final usable = await brightness(tester, 'SGD');
      await startAutoRefresh(tester);
      expect(await brightness(tester, 'SGD'), lessThan(usable * 0.6));
      sent.clear();

      await tapCode(tester, 'SGD');
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.enter);

      expect(sent, isEmpty);
      expect(pickerShows('USD'), findsOneWidget);
      expect(panel, findsOneWidget);

      await answer(tester);
      expectCardsIn('USD');
      expect(await brightness(tester, 'SGD'), closeTo(usable, 0.05));
      await tapCode(tester, 'SGD');

      expect(sent, ['sgd']);
      expectCardsIn('SGD');
    }, variant: windows);

    testWidgets(
      'cannot be opened with the keyboard while the first load runs',
      (tester) async {
        gate = Completer<void>();
        await openApp(tester);

        for (var i = 0; i < 6; i++) {
          await press(tester, LogicalKeyboardKey.tab);
          await press(tester, LogicalKeyboardKey.enter);
          await press(tester, LogicalKeyboardKey.space);
          expect(panel, findsNothing);
        }

        expect(sent, ['usd']);
        await answer(tester);
      },
      variant: windows,
    );

    testWidgets('opens again after a pick that failed, keeps the error while '
        'the user only looks, and recovers with the next pick', (tester) async {
      await openApp(tester);
      offline = true;
      await pick(tester, 'SEK');
      expect(find.text(offlineMessage), findsOneWidget);
      expect(pickerShows('SEK'), findsOneWidget);
      sent.clear();

      await openPanel(tester);
      await press(tester, LogicalKeyboardKey.escape);

      expect(panel, findsNothing);
      expect(sent, isEmpty);
      expect(find.text(offlineMessage), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      offline = false;
      await pick(tester, 'NOK');

      expect(find.text(offlineMessage), findsNothing);
      expect(sent, ['nok']);
      expectCardsIn('NOK');
    }, variant: windows);
  });

  group('F13 currency panel by keyboard', () {
    testWidgets('picks a currency and then another with no mouse at all, and '
        'remembers it (F2, F6)', (tester) async {
      await openApp(tester);
      for (final code in const ['JPY', 'ZAR', 'AUD']) {
        sent.clear();
        await tabToPicker(tester);
        await press(tester, LogicalKeyboardKey.enter);
        expect(panel, findsOneWidget);
        expect(focusedCode(), isNotNull, reason: 'standing on no code');

        await arrowTo(tester, code);
        expect(sent, isEmpty, reason: 'moving must not load');
        await press(tester, LogicalKeyboardKey.enter);

        expect(panel, findsNothing);
        expect(sent, [code.toLowerCase()]);
        expect(pickerShows(code), findsOneWidget);
        expectCardsIn(code);
      }

      await reopenApp(tester);
      expect(pickerShows('AUD'), findsOneWidget);
    }, variant: windows);

    testWidgets('closes with Esc and opens again, loading nothing', (
      tester,
    ) async {
      await openApp(tester);
      sent.clear();

      for (var i = 0; i < 2; i++) {
        await tabToPicker(tester);
        await press(tester, LogicalKeyboardKey.enter);
        expect(panel, findsOneWidget);
        await press(tester, LogicalKeyboardKey.arrowLeft);
        await press(tester, LogicalKeyboardKey.escape);
        expect(panel, findsNothing);
      }

      expect(sent, isEmpty);
      expect(pickerShows('USD'), findsOneWidget);
    }, variant: windows);

    for (final size in const [Size(1280, 720), Size(350, 470)]) {
      final at = '${size.width.toInt()}x${size.height.toInt()}';

      testWidgets(
        'moves to the next code in the direction of each arrow, never '
        'off the codes, at $at',
        (tester) async {
          await openApp(tester, size: size);
          await tabToPicker(tester);
          await press(tester, LogicalKeyboardKey.enter);

          for (final code in codes) {
            for (final MapEntry(key: key, value: direction) in arrows.entries) {
              await arrowTo(tester, code);
              final expected = neighbour(tester, code, direction);

              await press(tester, key);

              expect(panel, findsOneWidget);
              expect(focusedCode(), isNotNull, reason: '${key.keyLabel} $code');
              if (expected != null) {
                expect(
                  focusedCode(),
                  expected,
                  reason: '${key.keyLabel} $code',
                );
              }
            }
          }
        },
        variant: windows,
      );

      testWidgets('always shows clearly which code it stands on, on every one '
          'of them, at $at', (tester) async {
        await openApp(tester, size: size);
        await tabToPicker(tester);
        await press(tester, LogicalKeyboardKey.enter);

        final areas = <String, Rect>{};
        var here = focusedCode()!;
        areas[here] = FocusManager.instance.primaryFocus!.rect;
        var shown = await picture(tester);
        // Every code once, then back to the start: the one in use too.
        for (final code in [...codes, here]) {
          if (code == here) continue;
          await arrowTo(tester, code);
          final next = await picture(tester);
          areas[code] = FocusManager.instance.primaryFocus!.rect;

          expect(
            changed(shown, next, areas[code]!),
            greaterThan(40),
            reason: 'no mark appears on $code',
          );
          expect(
            changed(shown, next, areas[here]!),
            greaterThan(40),
            reason: 'the mark stays on $here after moving to $code',
          );
          here = code;
          shown = next;
        }
        expect(areas.keys, unorderedEquals(codes));
      }, variant: windows);

      testWidgets(
        'shows clearly that it stands on the currency button at $at',
        (tester) async {
          await openApp(tester, size: size);
          final before = await picture(tester);

          await tabToPicker(tester);
          final after = await picture(tester);

          expect(
            changed(before, after, tester.getRect(picker).inflate(6)),
            greaterThan(40),
          );
        },
        variant: windows,
      );
    }
  });

  group('F13 currency panel is glass', () {
    testWidgets('blurred, see-through and with a light edge, like the bar', (
      tester,
    ) async {
      await openApp(tester);
      expect(find.byType(BackdropFilter), findsOneWidget);

      await openPanel(tester);

      expect(find.byType(BackdropFilter), findsNWidgets(2));
      expect(panelGlass(), findsOneWidget);
      final filter = tester.widget<BackdropFilter>(panelGlass());
      expect('${filter.filter}', contains('blur'));
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: panelGlass(),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color!.a, inExclusiveRange(0, 1));
      const page = Color(0xFF282A36);
      double light(Color color) =>
          Color.alphaBlend(color, page).computeLuminance();
      final edge = (decoration.border! as Border).top;
      expect(edge.width, greaterThan(0));
      expect(light(edge.color), greaterThan(light(decoration.color!)));
    }, variant: windows);

    testWidgets('with every code readable over the lightest colour behind', (
      tester,
    ) async {
      await openApp(tester);
      await openPanel(tester);
      final fill =
          (tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: panelGlass(),
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration)
              .color!;
      final lightest = Color.alphaBlend(fill, foreground);

      for (final code in codes) {
        final element = find
            .descendant(of: currencyTile(code), matching: find.byType(RichText))
            .evaluate()
            .single;
        final fills = <Color>[];
        element.visitAncestorElements((ancestor) {
          final widget = ancestor.widget;
          if (widget is Material && widget.color != null) {
            fills.add(widget.color!);
          }
          if (widget case DecoratedBox(
            decoration: BoxDecoration(:final color?),
          ) when color != fill) {
            fills.add(color);
          }
          return widget is! BackdropFilter;
        });
        final background = fills.reversed.fold(
          lightest,
          (under, over) => Color.alphaBlend(over, under),
        );
        final color =
            (element.renderObject! as RenderParagraph).text.style!.color!;
        expect(
          contrast(Color.alphaBlend(color, background), background),
          greaterThanOrEqualTo(4.5),
          reason: '$code $color on $background',
        );
      }
    }, variant: windows);
  });
}
