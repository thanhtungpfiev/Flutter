import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_panel.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/segoe_ui.dart';
import '../../../../helpers/settings_panel.dart';

class MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

class MockThemeCubit extends MockCubit<ThemeChoice> implements ThemeCubit {}

const written = (fileName: '2026-12-28_140532.log', cannotWrite: false);
const failed = (fileName: null, cannotWrite: true);

SettingsState stateWith({
  LogThreshold level = LogThreshold.info,
  LogFileStatus status = written,
  int? size = 3355443,
  bool isReadingSize = false,
}) => SettingsState(
  fileLevel: level,
  consoleLevel: LogThreshold.info,
  fileStatus: status,
  size: size,
  isReadingSize: isReadingSize,
);

// Written here, not read from the app: the colors of F18 and, in the light
// theme, of F14.
const schemes = [
  (
    brightness: Brightness.dark,
    label: Color(0xFFCECFCC),
    value: Color(0xFFF8F8F2),
    accent: Color(0xFFBD93F9),
    onAccent: Color(0xFF21222C),
    info: Color(0xFF50FA7B),
    warning: Color(0xFFFFB86C),
    error: Color(0xFFFE7674),
    tint: Color(0xFF21222C),
    // Behind glass lies, at worst, the lightest colour of the app, and behind
    // a panel also the dim layer.
    behind: Color(0xFFF8F8F2),
    worst: Color(0xFF33343C),
  ),
  (
    brightness: Brightness.light,
    label: Color(0xFF595440),
    value: Color(0xFF1F1F1F),
    accent: Color(0xFF644AC9),
    onAccent: Color(0xFFFFFBEB),
    info: Color(0xFF175D0F),
    warning: Color(0xFF7B3F17),
    error: Color(0xFF992536),
    tint: Color(0xFFFFFBEB),
    behind: Color(0xFF1F1F1F),
    worst: Color(0xFFCECBBE),
  ),
];

const descriptions = {
  'Debug': 'Everything, including requests and file access',
  'Info': 'App start, price loads and all problems',
  'Warning': 'Problems the app recovered from, and errors',
  'Error': 'Only failures',
  'Off': 'Nothing is written to the log',
};

void main() {
  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  late MockSettingsCubit cubit;
  late StreamController<SettingsState> states;
  late MockThemeCubit themes;
  late int closed;

  setUpAll(() async {
    registerFallbackValue(LogThreshold.info);
    await loadSegoeUi();
  });

  setUp(() {
    cubit = MockSettingsCubit();
    states = StreamController<SettingsState>();
    closed = 0;
    themes = MockThemeCubit();
    whenListen(
      themes,
      const Stream<ThemeChoice>.empty(),
      initialState: ThemeChoice.system,
    );
    when(() => cubit.version).thenReturn('1.4.0+5');
    when(() => cubit.openLogFolder()).thenAnswer((_) async {});
  });

  Future<void> pumpPanel(
    WidgetTester tester, {
    SettingsState? state,
    double width = 540,
    double height = 470,
    double textScale = 1,
    bool isSmall = false,
    bool firstFrameOnly = false,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view
      ..physicalSize = Size(width, height)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    whenListen(cubit, states.stream, initialState: state ?? stateWith());
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(brightness),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: cubit),
            BlocProvider<ThemeCubit>.value(value: themes),
          ],
          child: Scaffold(
            body: Center(
              child: SettingsPanel(
                isSmall: isSmall,
                showsRing: true,
                onClosed: () => closed++,
              ),
            ),
          ),
        ),
      ),
    );
    if (!firstFrameOnly) await tester.pump();
  }

  Future<void> emit(WidgetTester tester, SettingsState state) async {
    states.add(state);
    await tester.pump();
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  Finder infoLine(String text) => find.bySemanticsLabel(text);

  bool isEnabled(WidgetTester tester) =>
      tester.widget<TextButton>(openFolderButton).onPressed != null;

  group('F16 what the panel says', () {
    testWidgets('shows the title, the levels, the version, the file, the '
        'folder and the size', (tester) async {
      await pumpPanel(tester);

      for (final text in [
        'Settings',
        'Log level',
        ...descriptions.keys,
        'Version',
        '1.4.0',
        'Log file',
        '2026-12-28_140532.log',
        'Folder',
        r'%LOCALAPPDATA%\bitcoin_ticker\logs',
        'Size',
        '3.2 MB of 50 MB',
        'Open log folder',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Cannot write to the log folder'), findsNothing);
      expect(find.byType(GlassPanel), findsOneWidget);
      expect(isEnabled(tester), isTrue);
    }, variant: windows);

    for (final MapEntry(key: name, value: description)
        in descriptions.entries) {
      testWidgets('fills $name and describes it', (tester) async {
        final level = LogThreshold.values.byName(name.toLowerCase());
        await pumpPanel(tester, state: stateWith(level: level));

        expect(find.text(description), findsOneWidget);
        for (final other in descriptions.keys) {
          final material = tester.widget<Material>(
            find
                .ancestor(
                  of: levelSegment(other),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(
            material.color == const Color(0xFFBD93F9),
            other == name,
            reason: other,
          );
        }
      }, variant: windows);
    }

    testWidgets('shows Theme above Log level', (tester) async {
      await pumpPanel(tester);

      expect(themeSegment('System'), findsOneWidget);
      expect(
        tester.getRect(find.text('Theme')).top,
        greaterThan(tester.getRect(find.text('Settings')).bottom),
      );
      expect(
        tester.getRect(themeSegment('System')).bottom,
        lessThan(tester.getRect(find.text('Log level')).top),
      );
    }, variant: windows);

    testWidgets('picks the pressed theme', (tester) async {
      await pumpPanel(tester);

      await pickTheme(tester, 'Light');

      verify(() => themes.select(ThemeChoice.light)).called(1);
      expect(closed, 0);
    }, variant: windows);

    for (final (size, isSmall) in const [
      (Size(350, 470), true),
      (Size(540, 470), false),
    ]) {
      for (final status in [written, failed]) {
        testWidgets('fits ${size.width.toInt()} × 470 without scrolling, '
            '${status.cannotWrite ? 'with' : 'without'} the log warning', (
          tester,
        ) async {
          await pumpPanel(
            tester,
            width: size.width,
            height: size.height,
            isSmall: isSmall,
            state: stateWith(status: status),
          );

          final scrollable = tester.state<ScrollableState>(
            find.descendant(
              of: find.byType(GlassPanel),
              matching: find.byType(Scrollable),
            ),
          );
          expect(scrollable.position.maxScrollExtent, 0);
          final height = tester.getSize(find.byType(GlassPanel)).height;
          final expected = isSmall ? 370.0 : 420.0;
          expect(height, closeTo(expected + (status.cannotWrite ? 25 : 0), 1));
        }, variant: windows);
      }
    }

    testWidgets('picks the pressed level for the file', (tester) async {
      await pumpPanel(tester);

      await pickLogLevel(tester, 'Debug');

      verify(() => cubit.selectFileLevel(LogThreshold.debug)).called(1);
      verifyNever(() => cubit.selectConsoleLevel(any()));
      expect(closed, 0);
    }, variant: windows);

    testWidgets('says None at Off, and keeps the size', (tester) async {
      await pumpPanel(tester, state: stateWith(level: LogThreshold.off));

      expect(find.text('None'), findsOneWidget);
      expect(find.text('3.2 MB of 50 MB'), findsOneWidget);
      expect(isEnabled(tester), isTrue);
    }, variant: windows);

    testWidgets('leaves the size empty while it is measured, and says Unknown '
        'when it cannot be', (tester) async {
      await pumpPanel(
        tester,
        state: stateWith(size: null, isReadingSize: true),
      );
      expect(find.text('Unknown'), findsNothing);
      expect(infoLine('Size, '), findsOneWidget);

      await emit(tester, stateWith(size: null));

      expect(find.text('Unknown'), findsOneWidget);
      expect(find.text('Cannot write to the log folder'), findsNothing);
    }, variant: windows);

    testWidgets(
      'warns, and locks the button, while the log cannot be written',
      (tester) async {
        await pumpPanel(tester);

        await emit(tester, stateWith(status: failed));

        expect(find.text('Cannot write to the log folder'), findsOneWidget);
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        expect(find.text('None'), findsOneWidget);
        expect(find.text('Unknown'), findsOneWidget);
        expect(isEnabled(tester), isFalse);
        expect(tester.takeAnnouncements().map((a) => a.message), [
          'Cannot write to the log folder',
        ]);
        await tester.tap(openFolderButton);
        verifyNever(() => cubit.openLogFolder());

        await emit(tester, stateWith());

        expect(find.text('Cannot write to the log folder'), findsNothing);
        expect(find.text('3.2 MB of 50 MB'), findsOneWidget);
        expect(isEnabled(tester), isTrue);
        expect(tester.takeAnnouncements(), isEmpty);
      },
      variant: windows,
    );

    testWidgets('opens the log folder from its button', (tester) async {
      await pumpPanel(tester);

      await tester.tap(openFolderButton);

      verify(() => cubit.openLogFolder()).called(1);
    }, variant: windows);
  });

  group('F16 keyboard', () {
    testWidgets('Tab goes round close, theme, level, folder, from the close '
        'button it opens on', (tester) async {
      await pumpPanel(tester);
      final close = find.byTooltip('Close');
      expect(holdsFocus(tester, close), isTrue);

      for (final target in [
        themeSegment('System'),
        levelSegment('Info'),
        openFolderButton,
        close,
      ]) {
        await press(tester, LogicalKeyboardKey.tab);
        expect(holdsFocus(tester, target), isTrue, reason: '$target');
      }

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (final target in [
        openFolderButton,
        levelSegment('Info'),
        themeSegment('System'),
        close,
      ]) {
        await press(tester, LogicalKeyboardKey.tab);
        expect(holdsFocus(tester, target), isTrue, reason: '$target');
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    }, variant: windows);

    testWidgets('moves between levels with the arrows without picking, and '
        'stops at both ends', (tester) async {
      await pumpPanel(tester);
      await tabTo(tester, levelSegment('Info'));

      for (final (key, name) in [
        (LogicalKeyboardKey.arrowLeft, 'Debug'),
        (LogicalKeyboardKey.arrowUp, 'Debug'),
        (LogicalKeyboardKey.arrowRight, 'Info'),
        (LogicalKeyboardKey.arrowDown, 'Warning'),
        (LogicalKeyboardKey.arrowRight, 'Error'),
        (LogicalKeyboardKey.arrowRight, 'Off'),
        (LogicalKeyboardKey.arrowDown, 'Off'),
      ]) {
        await press(tester, key);
        expect(holdsFocus(tester, levelSegment(name)), isTrue, reason: name);
      }
      verifyNever(() => cubit.selectFileLevel(any()));

      // The levels are one stop, wherever the arrows went.
      await press(tester, LogicalKeyboardKey.tab);
      expect(holdsFocus(tester, openFolderButton), isTrue);
    }, variant: windows);

    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
      LogicalKeyboardKey.space,
    ]) {
      testWidgets('picks the focused level with ${key.debugName}', (
        tester,
      ) async {
        await pumpPanel(tester);
        await tabTo(tester, levelSegment('Info'));
        await press(tester, LogicalKeyboardKey.arrowRight);

        // The test simulator has no Windows code for the keypad Enter.
        await tester.sendKeyEvent(key, platform: 'linux');
        await tester.pump();

        verify(() => cubit.selectFileLevel(LogThreshold.warning)).called(1);
        expect(holdsFocus(tester, levelSegment('Warning')), isTrue);
      }, variant: windows);
    }

    testWidgets('does not press anything for a key still held', (tester) async {
      await pumpPanel(tester);

      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      await tester.pump();

      expect(closed, 0);
    }, variant: windows);

    testWidgets('closes from the close button and with Esc', (tester) async {
      await pumpPanel(tester);

      await tester.tap(find.byTooltip('Close'));
      expect(closed, 1);

      await press(tester, LogicalKeyboardKey.escape);
      expect(closed, 2);
    }, variant: windows);

    testWidgets('moves the focus to the close button when the focused folder '
        'button is locked, and Esc still closes', (tester) async {
      await pumpPanel(tester);
      await tabTo(tester, openFolderButton);

      await emit(tester, stateWith(status: failed));

      expect(holdsFocus(tester, find.byTooltip('Close')), isTrue);
      await press(tester, LogicalKeyboardKey.escape);
      expect(closed, 1);
      // A locked button is no stop.
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.tab);
      expect(holdsFocus(tester, find.byTooltip('Close')), isTrue);
    }, variant: windows);

    testWidgets('rings the focused control', (tester) async {
      await pumpPanel(tester);
      await tabTo(tester, levelSegment('Info'));

      final ring = find.ancestor(
        of: levelSegment('Info'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border?.top.color ==
                  const Color(0xFF8BE9FD),
        ),
      );
      expect(ring, findsOneWidget);
    }, variant: windows);
  });

  group('F16 screen reader', () {
    testWidgets('names the dialog, the group and each level with whether it is '
        'selected, and each line as one', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPanel(tester);

      final dialog = find.bySemanticsLabel('Settings').first;
      expect(tester.getSemantics(dialog).role, SemanticsRole.dialog);
      expect(find.bySemanticsLabel('Log level'), findsWidgets);
      for (final name in descriptions.keys) {
        expect(
          tester.getSemantics(levelSegment(name)),
          isSemantics(
            label: name,
            isInMutuallyExclusiveGroup: true,
            hasCheckedState: true,
            isChecked: name == 'Info',
            isButton: false,
          ),
          reason: name,
        );
      }
      for (final line in [
        'Version, 1.4.0',
        'Log file, 2026-12-28_140532.log',
        r'Folder, %LOCALAPPDATA%\bitcoin_ticker\logs',
        'Size, 3.2 MB of 50 MB',
      ]) {
        expect(infoLine(line), findsOneWidget, reason: line);
      }
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
      handle.dispose();
    }, variant: windows);
  });

  group('F16 text size', () {
    testWidgets('puts two levels in a row, and labels above values, when the '
        'text is large', (tester) async {
      await pumpPanel(tester, width: 350, isSmall: true);
      double top(String name) => tester.getRect(levelSegment(name)).top;
      expect({for (final name in descriptions.keys) top(name)}, hasLength(1));
      expect(tester.getSize(levelSegment('Info')).height, 44);
      expect(
        tester.getRect(find.text('Version')).top,
        tester.getRect(find.text('1.4.0')).top,
      );

      await pumpPanel(tester, width: 350, isSmall: true, textScale: 1.5);

      expect(top('Debug'), top('Info'));
      expect(top('Warning'), top('Error'));
      expect(top('Warning'), greaterThan(top('Debug')));
      expect(
        tester.getSize(levelSegment('Off')).width,
        tester.getSize(levelSegment('Debug')).width,
      );
      expect(
        tester.getRect(find.text('1.4.0')).top,
        greaterThan(tester.getRect(find.text('Version')).top),
      );
    }, variant: windows);

    for (final textScale in [1.0, 1.5, 2.25]) {
      testWidgets('keeps every text whole at $textScale, scrolling to the last '
          'control', (tester) async {
        await pumpPanel(
          tester,
          width: 350,
          state: stateWith(status: failed),
          textScale: textScale,
          isSmall: true,
        );

        for (final element in find.byType(RichText).evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          final painter = TextPainter(
            text: paragraph.text,
            textDirection: TextDirection.ltr,
            textScaler: paragraph.textScaler,
          )..layout(maxWidth: paragraph.size.width);
          expect(
            paragraph.size.height,
            greaterThanOrEqualTo(painter.height - 0.5),
            reason: paragraph.text.toPlainText(),
          );
          painter.dispose();
        }
        await tester.ensureVisible(openFolderButton);
        await tester.pump();
        expect(openFolderButton.hitTestable(), findsOneWidget);
        final panel = tester.getRect(find.byType(GlassPanel));
        expect(panel.width, 326);
        expect(panel.height, lessThanOrEqualTo(446));
      }, variant: windows);
    }

    testWidgets('scrolls the focused theme segment into view', (tester) async {
      await pumpPanel(tester, width: 350, textScale: 2.25, isSmall: true);
      await tabTo(tester, openFolderButton);
      await tester.pumpAndSettle();

      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(holdsFocus(tester, themeSegment('System')), isTrue);
      expect(themeSegment('System').hitTestable(), findsOneWidget);
    }, variant: windows);

    testWidgets('brings the close button into view when Tab wraps to it', (
      tester,
    ) async {
      await pumpPanel(tester, width: 350, textScale: 2.25, isSmall: true);
      await tabTo(tester, openFolderButton);
      await tester.pumpAndSettle();

      await press(tester, LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Close').hitTestable(), findsOneWidget);
    }, variant: windows);
  });

  for (final scheme in schemes) {
    group('F18 color of the level sentence, ${scheme.brightness.name}', () {
      final labelColor = scheme.label;
      final valueColor = scheme.value;
      final worst = scheme.worst;
      final sentenceColors = {
        'Debug': scheme.label,
        'Info': scheme.info,
        'Warning': scheme.warning,
        'Error': scheme.error,
        'Off': scheme.label,
      };

      Color colorOf(WidgetTester tester, String text) =>
          tester.widget<Text>(find.text(text)).style!.color!;

      Color colorOfSentence(WidgetTester tester, String name) =>
          colorOf(tester, descriptions[name]!);

      /// The five segments, the labels and a value keep their colors.
      void expectTheRestUnchanged(WidgetTester tester, String chosen) {
        for (final name in descriptions.keys) {
          final word = tester.widget<Text>(
            find.descendant(of: levelSegment(name), matching: find.text(name)),
          );
          expect(
            word.style!.color,
            name == chosen ? scheme.onAccent : valueColor,
            reason: name,
          );
          final fill = tester.widget<Material>(
            find
                .ancestor(
                  of: levelSegment(name),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(
            fill.color,
            name == chosen ? scheme.accent : valueColor.withValues(alpha: 0.08),
            reason: name,
          );
        }
        expect(colorOf(tester, 'Log level'), labelColor);
        expect(colorOf(tester, 'Version'), labelColor);
        expect(colorOf(tester, '1.4.0'), valueColor);
      }

      for (final MapEntry(key: name, value: color) in sentenceColors.entries) {
        final level = LogThreshold.values.byName(name.toLowerCase());

        testWidgets('writes the sentence of $name in its color from the first '
            'frame, and nothing else in it', (tester) async {
          await pumpPanel(
            tester,
            state: stateWith(level: level),
            firstFrameOnly: true,
            brightness: scheme.brightness,
          );

          expect(colorOfSentence(tester, name), color);
          expectTheRestUnchanged(tester, name);
        }, variant: windows);

        testWidgets('keeps the sentence of $name at 4.5:1 or more', (
          tester,
        ) async {
          await pumpPanel(
            tester,
            state: stateWith(level: level),
            brightness: scheme.brightness,
          );

          final a = colorOfSentence(tester, name).computeLuminance();
          final b = worst.computeLuminance();
          expect((max(a, b) + 0.05) / (min(a, b) + 0.05), greaterThan(4.5));
        }, variant: windows);
      }

      for (final name in const ['Warning', 'Error']) {
        testWidgets(
          'keeps the warning orange, with its sign, when the log cannot '
          'be written at $name',
          (tester) async {
            final orange = scheme.warning;
            final level = LogThreshold.values.byName(name.toLowerCase());
            await pumpPanel(
              tester,
              state: stateWith(level: level, status: failed),
              brightness: scheme.brightness,
            );

            expect(colorOfSentence(tester, name), sentenceColors[name]);
            expect(colorOf(tester, 'Cannot write to the log folder'), orange);
            final sign = tester.widget<Icon>(
              find.byIcon(Icons.warning_amber_rounded),
            );
            expect(sign.color, orange);
          },
          variant: windows,
        );
      }

      testWidgets('changes the color together with the sentence', (
        tester,
      ) async {
        await pumpPanel(tester, brightness: scheme.brightness);

        for (final name in const ['Warning', 'Error', 'Off', 'Debug', 'Info']) {
          final level = LogThreshold.values.byName(name.toLowerCase());
          await emit(tester, stateWith(level: level));

          expect(colorOfSentence(tester, name), sentenceColors[name]);
          expectTheRestUnchanged(tester, name);
        }
      }, variant: windows);

      testWidgets(
        'keeps the color of the chosen level while another is focused',
        (tester) async {
          await pumpPanel(tester, brightness: scheme.brightness);
          await tabTo(tester, levelSegment('Info'));

          await press(tester, LogicalKeyboardKey.arrowRight);

          expect(holdsFocus(tester, levelSegment('Warning')), isTrue);
          expect(colorOfSentence(tester, 'Info'), sentenceColors['Info']);
        },
        variant: windows,
      );
    });

    group('F13 glass, ${scheme.brightness.name}', () {
      final glass = Color.alphaBlend(
        scheme.tint.withValues(alpha: 0.78),
        scheme.behind,
      );

      double contrast(Color text, Color background) {
        final a = text.computeLuminance();
        final b = background.computeLuminance();
        return (max(a, b) + 0.05) / (min(a, b) + 0.05);
      }

      testWidgets('keeps every text at 4.5:1 or more', (tester) async {
        await pumpPanel(
          tester,
          state: stateWith(status: failed),
          brightness: scheme.brightness,
        );

        for (final element in find.byType(RichText).evaluate()) {
          final text = element.widget as RichText;
          // Icons are RichText too, and the locked button is faded on purpose.
          final plain = text.text.toPlainText();
          if (plain.codeUnitAt(0) > 0x7f || plain == 'Open log folder') {
            continue;
          }
          var background = glass;
          element.visitAncestorElements((ancestor) {
            final widget = ancestor.widget;
            if (widget is GlassPanel) return false;
            if (widget case Material(:final color?) when color.a > 0) {
              background = Color.alphaBlend(color, glass);
              return false;
            }
            return true;
          });
          expect(
            contrast(text.text.style!.color!, background),
            greaterThanOrEqualTo(4.5),
            reason: plain,
          );
        }
      }, variant: windows);

      testWidgets(
        'keeps Open log folder at 4.5:1 or more, also under the mouse',
        (tester) async {
          await pumpPanel(tester, brightness: scheme.brightness);

          void expectReadable(double fill) {
            final text = tester
                .renderObject<RenderParagraph>(find.text('Open log folder'))
                .text
                .style!
                .color!;
            final background = tester.widget<Material>(
              find.descendant(
                of: openFolderButton,
                matching: find.byType(Material),
              ),
            );
            expect(background.color, scheme.value.withValues(alpha: fill));
            expect(
              contrast(text, Color.alphaBlend(background.color!, glass)),
              greaterThanOrEqualTo(4.5),
            );
          }

          expectReadable(0.08);
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);
          await mouse.moveTo(tester.getCenter(openFolderButton));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expectReadable(0.12);
        },
        variant: windows,
      );
    });
  }
}
