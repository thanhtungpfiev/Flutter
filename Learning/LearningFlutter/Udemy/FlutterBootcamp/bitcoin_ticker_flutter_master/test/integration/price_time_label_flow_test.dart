import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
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

import '../helpers/price_card.dart';

/// F12 from the user's side: real DI graph from `init()`, only `http.Client`,
/// `FileSystem` and `Clock` are replaced. The expected label is written here
/// from the requirement, with the time zone of the machine running the test;
/// run with `TZ=IST-5:30` and `TZ=NST3:30` to see the other forms.
void main() {
  late MemoryFileSystem disk;
  late DateTime wall;
  late bool failWrites;
  late bool offline;
  // While true, requests wait in [held] until the test answers them.
  late bool hold;
  late List<({String currency, Completer<http.Response> answer})> held;
  late int requests;

  // The numbers are the same for every currency and every load, so only the
  // time on the label can tell two loads apart.
  http.Response ok(String currency) => http.Response(
    '{"bitcoin":{"$currency":46942.5},"ethereum":{"$currency":1466},'
    '"litecoin":{"$currency":39.36}}',
    200,
  );

  Future<void> bootApp() async {
    await init();
    await sl.unregister<FileSystem>();
    sl.registerLazySingleton<FileSystem>(() => disk);
    await sl.unregister<Clock>();
    sl.registerLazySingleton<Clock>(
      () =>
          () => wall,
    );
    await sl.unregister<http.Client>();
    sl.registerLazySingleton<http.Client>(
      () => MockClient((request) {
        requests++;
        final currency = request.url.queryParameters['vs_currencies'] ?? '';
        if (hold) {
          final answer = Completer<http.Response>();
          held.add((currency: currency, answer: answer));
          return answer.future;
        }
        if (offline) throw http.ClientException('offline');
        return Future.value(ok(currency));
      }),
    );
  }

  setUp(() async {
    failWrites = false;
    offline = false;
    hold = false;
    held = [];
    requests = 0;
    disk = MemoryFileSystem(
      style: FileSystemStyle.windows,
      opHandle: (path, operation) {
        if (failWrites && operation == FileSystemOp.write) {
          throw FileSystemException('disk full', path);
        }
      },
    );
    wall = DateTime(2026, 12, 24, 14, 5, 32);
    await bootApp();
  });

  tearDown(() => sl.reset());

  const orange = Color(0xFFFFB86C);
  final refresh = find.byTooltip('Refresh');
  final picker = find.byType(DropdownButton<String>);
  final retry = find.widgetWithText(SnackBarAction, 'Retry');
  final anyLabel = find.textContaining('Prices from');

  /// The form F12 gives: `Prices from 24 Dec, 14:05:32 GMT+7`.
  String expected(DateTime at, {String separator = ' '}) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    String two(int n) => '$n'.padLeft(2, '0');
    final offset = at.timeZoneOffset;
    final minutes = offset.inMinutes.abs();
    final zone =
        'GMT${offset.isNegative ? '-' : '+'}${minutes ~/ 60}'
        '${minutes % 60 == 0 ? '' : ':${two(minutes % 60)}'}';
    return 'Prices from ${at.day} ${months[at.month - 1]},$separator'
        '${two(at.hour)}:${two(at.minute)}:${two(at.second)} $zone';
  }

  Set<Color> labelColors(WidgetTester tester) {
    final paragraph = tester.renderObject<RenderParagraph>(anyLabel);
    final colors = <Color>{};
    void visit(InlineSpan span, Color? inherited) {
      final color = span.style?.color ?? inherited;
      if (span is TextSpan) {
        if (span.text != null) colors.add(Color(color!.toARGB32()));
        for (final child in span.children ?? const <InlineSpan>[]) {
          visit(child, color);
        }
      }
    }

    visit(paragraph.text, null);
    return colors;
  }

  Color titleColor(WidgetTester tester) => tester
      .renderObject<RenderParagraph>(find.textContaining('Coin Ticker'))
      .text
      .style!
      .color!;

  /// Fails unless the three cards have prices in [currency] and the one
  /// label reads the time [at] in the normal or the warning colour.
  void expectPrices(
    WidgetTester tester,
    DateTime at, {
    required bool warning,
    String currency = 'USD',
  }) {
    expect(priceCard('BTC', '46,942.50', currency), findsOneWidget);
    expect(priceCard('ETH', '1,466.00', currency), findsOneWidget);
    expect(priceCard('LTC', '39.36', currency), findsOneWidget);
    expect(anyLabel, findsOneWidget);
    expect(find.text(expected(at)), findsOneWidget);
    expect(labelColors(tester), {
      warning ? orange : Color(titleColor(tester).toARGB32()),
    });
    expect(titleColor(tester), isNot(orange));
  }

  void expectNoPrices() {
    expect(
      find.descendant(of: find.byType(CryptoCard), matching: find.text('?')),
      findsNWidgets(3),
    );
    expect(anyLabel, findsNothing);
  }

  Future<void> settle(WidgetTester tester) async {
    if (held.every((request) => request.answer.isCompleted)) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(await createApp());
    await settle(tester);
  }

  Future<void> reopenApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await sl.reset();
    await bootApp();
    await openApp(tester);
  }

  Future<void> tapRefresh(WidgetTester tester) async {
    await tester.tap(refresh);
    await settle(tester);
  }

  Future<void> tapRetry(WidgetTester tester) async {
    await tester.tap(retry);
    await settle(tester);
  }

  Future<void> pick(WidgetTester tester, String currency) async {
    await tester.tap(picker);
    await settle(tester);
    // A currency below the selected one can be outside the open list.
    await tester.ensureVisible(find.text(currency).last);
    await settle(tester);
    await tester.tap(find.text(currency).last);
    await settle(tester);
  }

  Future<void> autoRefresh(WidgetTester tester) async {
    final before = requests;
    await tester.pump(const Duration(seconds: 60));
    await settle(tester);
    expect(requests, before + 1);
  }

  Future<void> answerOk(WidgetTester tester) async {
    held.last.answer.complete(ok(held.last.currency));
    await settle(tester);
  }

  Future<void> answerOffline(WidgetTester tester) async {
    held.last.answer.completeError(http.ClientException('offline'));
    await settle(tester);
  }

  final first = DateTime(2026, 12, 24, 14, 5, 32);
  final second = DateTime(2026, 12, 24, 14, 6, 7);
  final third = DateTime(2026, 12, 25, 0, 0, 9);

  final userLoads = <String, Future<void> Function(WidgetTester)>{
    'Refresh': tapRefresh,
    'an auto refresh': (tester) async {
      await tester.pump(const Duration(seconds: 60));
      await settle(tester);
    },
  };

  group('F12 the label is the time of the prices on the cards', () {
    for (final at in [
      DateTime(2026, 12, 24, 14, 5, 32),
      DateTime(2027, 1, 3, 9, 4, 1),
      DateTime(2027, 6, 30, 23, 59, 59),
      DateTime(2027, 9, 1),
    ]) {
      testWidgets('writes date, 24-hour time with seconds and GMT offset for '
          '$at', (tester) async {
        wall = at;

        await openApp(tester);

        expectPrices(tester, at, warning: false);
      });
    }

    for (final MapEntry(key: name, value: load) in userLoads.entries) {
      testWidgets('keeps the old time and normal colour while $name is '
          'running, then takes the new time although no number changed', (
        tester,
      ) async {
        await openApp(tester);
        hold = true;
        wall = second;

        await load(tester);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expectPrices(tester, first, warning: false);

        await answerOk(tester);
        expectPrices(tester, second, warning: false);
      });

      testWidgets('turns orange with the old time when $name fails, stays so '
          'during the next reload, and recovers', (tester) async {
        await openApp(tester);
        hold = true;
        wall = second;

        await load(tester);
        await answerOffline(tester);
        expectPrices(tester, first, warning: true);

        await load(tester);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expectPrices(tester, first, warning: true);

        wall = third;
        await answerOk(tester);
        expectPrices(tester, third, warning: false);
      });
    }

    testWidgets('keeps the orange label during Retry and turns normal with the '
        'new time when Retry succeeds', (tester) async {
      await openApp(tester);
      offline = true;
      await tapRefresh(tester);
      hold = true;
      wall = second;

      await tapRetry(tester);
      expectPrices(tester, first, warning: true);
      await answerOk(tester);

      expectPrices(tester, second, warning: false);
    });

    testWidgets('turns orange with the old time when Refresh times out', (
      tester,
    ) async {
      await openApp(tester);
      hold = true;
      wall = second;
      await tapRefresh(tester);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(find.text('Request timed out'), findsOneWidget);
      expectPrices(tester, first, warning: true);
    });

    testWidgets('shows the new time in the normal colour when the load works '
        'but the prices cannot be saved', (tester) async {
      await openApp(tester);
      failWrites = true;
      wall = second;

      await tapRefresh(tester);

      expectPrices(tester, second, warning: false);
    });
  });

  group('F12 saved prices are labelled with their own time in orange', () {
    testWidgets('while the app is opening, then normal with the new time', (
      tester,
    ) async {
      await openApp(tester);
      hold = true;
      wall = third;

      await reopenApp(tester);
      expectPrices(tester, first, warning: true);

      await answerOk(tester);
      expectPrices(tester, third, warning: false);
    });

    testWidgets('after opening offline, during Retry, then normal', (
      tester,
    ) async {
      await openApp(tester);
      offline = true;
      wall = second;
      await reopenApp(tester);
      expectPrices(tester, first, warning: true);
      hold = true;

      await tapRetry(tester);
      expectPrices(tester, first, warning: true);
      await answerOk(tester);

      expectPrices(tester, second, warning: false);
    });

    testWidgets('of the picked currency, not of the one before, until its '
        'load ends', (tester) async {
      await openApp(tester); // USD at first
      wall = second;
      await pick(tester, 'SGD');
      expectPrices(tester, second, warning: false, currency: 'SGD');
      hold = true;
      wall = third;

      await pick(tester, 'USD');
      expectPrices(tester, first, warning: true);
      await answerOk(tester);
      expectPrices(tester, third, warning: false);

      await pick(tester, 'SGD');
      expectPrices(tester, second, warning: true, currency: 'SGD');
      await answerOffline(tester);
      expectPrices(tester, second, warning: true, currency: 'SGD');
    });
  });

  group('F12 no label on cards showing ?', () {
    testWidgets('on the very first start, until a load succeeds', (
      tester,
    ) async {
      hold = true;
      await openApp(tester);
      expectNoPrices();

      await answerOffline(tester);
      expectNoPrices();

      await tapRetry(tester);
      expectNoPrices();
      wall = second;
      await answerOk(tester);

      expectPrices(tester, second, warning: false);
    });

    testWidgets('for a currency never loaded, and the label of the other '
        'currency comes back in orange offline', (tester) async {
      await openApp(tester);
      offline = true;
      wall = second;

      await pick(tester, 'SGD');
      expectNoPrices();
      await autoRefresh(tester);
      expectNoPrices();
      await pick(tester, 'USD');

      expectPrices(tester, first, warning: true);
    });
  });

  group('F12 label colours', () {
    testWidgets('both have a contrast of at least 4.5:1 on the app bar', (
      tester,
    ) async {
      double contrast(Color a, Color b) {
        final la = a.computeLuminance();
        final lb = b.computeLuminance();
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
      }

      await openApp(tester);
      final background = tester
          .widget<Material>(
            find
                .descendant(
                  of: find.byType(AppBar),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color!;
      expect(background.a, 1);
      final normal = labelColors(tester).single;
      offline = true;
      await tapRefresh(tester);
      final warning = labelColors(tester).single;

      expect(warning, isNot(normal));
      for (final color in [normal, warning]) {
        expect(
          contrast(Color.alphaBlend(color, background), background),
          greaterThanOrEqualTo(4.5),
          reason: '$color on $background',
        );
      }
    });
  });

  group('F12 label at the minimum window size', () {
    late Size minSize;
    final windows = TargetPlatformVariant.only(TargetPlatform.windows);

    setUpAll(() async {
      const runnerPath = 'windows/runner/flutter_window.cpp';
      final runner = File(runnerPath).readAsStringSync();
      double constant(String name) {
        final matches = RegExp(
          '^constexpr int $name = (\\d+);\$',
          multiLine: true,
        ).allMatches(runner).toList();
        if (matches.length != 1) {
          fail(
            'Expected exactly one line "constexpr int $name = <n>;" in '
            '$runnerPath.',
          );
        }
        return double.parse(matches.single.group(1)!);
      }

      minSize = Size(constant('kMinClientWidth'), constant('kMinClientHeight'));

      // Without the real fonts the widths mean nothing (TESTING.md 3).
      final windir = Platform.environment['WINDIR'];
      if (windir == null || windir.isEmpty) {
        fail('WINDIR is not set; F12 tests measure with its fonts.');
      }
      for (final (family, file) in [
        ('Segoe UI', 'segoeui.ttf'),
        ('Segoe UI Emoji', 'seguiemj.ttf'),
      ]) {
        final fontFile = File('$windir\\Fonts\\$file');
        if (!fontFile.existsSync()) {
          fail('$family not found at ${fontFile.path}');
        }
        final bytes = fontFile.readAsBytesSync();
        await (FontLoader(
          family,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    });

    /// Opens the app as `MyApp` builds it, adding only the emoji fallback
    /// that Windows has and the test engine lacks.
    Future<void> openWithWindowsFonts(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openApp(tester);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      await tester.pumpWidget(const SizedBox());
      const fallback = ['Segoe UI Emoji'];
      final theme = app.theme!;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.copyWith(
            textTheme: theme.textTheme.apply(fontFamilyFallback: fallback),
            primaryTextTheme: theme.primaryTextTheme.apply(
              fontFamilyFallback: fallback,
            ),
          ),
          home: app.home,
        ),
      );
      await settle(tester);
    }

    void expectWhole(WidgetTester tester, Finder text, {required int lines}) {
      final paragraph = tester.renderObject<RenderParagraph>(text);
      final painter = TextPainter(
        text: paragraph.text,
        textDirection: paragraph.textDirection,
        textScaler: paragraph.textScaler,
      )..layout();
      addTearDown(painter.dispose);
      final shown = paragraph.text.toPlainText();
      expect(painter.computeLineMetrics().length, lines, reason: shown);
      expect(
        paragraph.size.width + 0.01,
        greaterThanOrEqualTo(painter.width),
        reason: '"$shown" gets less width than it needs',
      );
      expect(
        paragraph.size.height + 0.01,
        greaterThanOrEqualTo(painter.height),
        reason: '"$shown" gets less height than it needs',
      );
      expect(paragraph.didExceedMaxLines, isFalse, reason: shown);
      final bar = tester.getRect(find.byType(AppBar));
      final rect = tester.getRect(text);
      expect(bar.expandToInclude(rect), bar, reason: '"$shown" leaves the bar');
    }

    void expectBarWhole(WidgetTester tester, DateTime at) {
      expect(tester.takeException(), isNull);
      expect(find.text(expected(at, separator: '\n')), findsOneWidget);
      final title = find.textContaining('Coin Ticker');
      // The emoji font is in use, so the title has its real width.
      expect(tester.getSize(title).width, greaterThan(120));
      expectWhole(tester, anyLabel, lines: 2);
      expectWhole(tester, title, lines: 1);

      final titleRect = tester.getRect(title);
      final label = tester.getRect(anyLabel);
      final button = tester.getRect(
        find.widgetWithIcon(IconButton, Icons.refresh),
      );
      expect(titleRect.right, lessThanOrEqualTo(label.left));
      expect(label.right, lessThanOrEqualTo(button.left));
      expect(button.right, lessThanOrEqualTo(minSize.width));
      final bar = tester.getRect(find.byType(AppBar));
      expect(bar.expandToInclude(button), bar);
    }

    // A wide label: two-digit day and the widest month name.
    for (final at in [
      DateTime(2026, 12, 24, 14, 5, 32),
      DateTime(2027, 5, 28, 20, 8, 48),
    ]) {
      testWidgets(
        'splits after the date and cuts neither label, app name nor Refresh, '
        'for $at, in both colours',
        (tester) async {
          wall = at;
          await openWithWindowsFonts(tester, minSize);
          expectBarWhole(tester, at);

          offline = true;
          await tapRefresh(tester);

          expect(labelColors(tester), {orange});
          expectBarWhole(tester, at);
        },
        variant: windows,
      );
    }

    testWidgets('goes back to one line when the window is widened', (
      tester,
    ) async {
      await openWithWindowsFonts(tester, minSize);

      tester.view.physicalSize = const Size(1280, 720);
      await tester.pumpAndSettle();

      expect(find.text(expected(first)), findsOneWidget);
      expectWhole(tester, anyLabel, lines: 1);
    }, variant: windows);
  });
}
