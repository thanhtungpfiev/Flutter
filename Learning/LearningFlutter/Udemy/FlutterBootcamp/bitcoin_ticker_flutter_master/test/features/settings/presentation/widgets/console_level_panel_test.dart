import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/core/ui/glass_panel.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/console_level_panel.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/settings_panel.dart';

class MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

void main() {
  late MockSettingsCubit cubit;

  SettingsState stateWith(LogThreshold level) => SettingsState(
    fileLevel: LogThreshold.debug,
    consoleLevel: level,
    fileStatus: (fileName: null, cannotWrite: false),
  );

  Future<void> pumpPanel(
    WidgetTester tester,
    LogThreshold level, {
    Stream<SettingsState> states = const Stream<SettingsState>.empty(),
    bool firstFrameOnly = false,
    Brightness brightness = Brightness.dark,
  }) async {
    cubit = MockSettingsCubit();
    whenListen(cubit, states, initialState: stateWith(level));
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(brightness),
        home: BlocProvider<SettingsCubit>.value(
          value: cubit,
          child: Scaffold(
            body: Center(
              child: ConsoleLevelPanel(
                isSmall: false,
                showsRing: false,
                onClosed: () {},
              ),
            ),
          ),
        ),
      ),
    );
    if (!firstFrameOnly) await tester.pump();
  }

  testWidgets('shows only its title, the levels of the console and the '
      'description', (tester) async {
    await pumpPanel(tester, LogThreshold.off);

    expect(find.text('Console log level'), findsOneWidget);
    expect(find.text('Nothing is printed to the console'), findsOneWidget);
    expect(find.text('Log level'), findsNothing);
    expect(find.text('Version'), findsNothing);
    expect(find.byType(GlassPanel), findsOneWidget);
    expect(holdsFocus(tester, find.byTooltip('Close')), isTrue);
  });

  testWidgets('describes the other levels as the settings do', (tester) async {
    await pumpPanel(tester, LogThreshold.error);

    expect(find.text('Only failures'), findsOneWidget);
  });

  // Written here, not read from the app: the sentences and colors of F18. The
  // level of the file is Debug throughout.
  const sentences = {
    LogThreshold.debug: 'Everything, including requests and file access',
    LogThreshold.info: 'App start, price loads and all problems',
    LogThreshold.warning: 'Problems the app recovered from, and errors',
    LogThreshold.error: 'Only failures',
    LogThreshold.off: 'Nothing is printed to the console',
  };

  Color colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color!;

  double contrast(Color a, Color b) {
    final x = a.computeLuminance();
    final y = b.computeLuminance();
    return (max(x, y) + 0.05) / (min(x, y) + 0.05);
  }

  for (final scheme in const [
    (
      brightness: Brightness.dark,
      label: Color(0xFFCECFCC),
      info: Color(0xFF50FA7B),
      warning: Color(0xFFFFB86C),
      error: Color(0xFFFE7674),
      text: Color(0xFFF8F8F2),
      accent: Color(0xFFBD93F9),
      onAccent: Color(0xFF21222C),
      // Behind a panel lies, at worst, #F8F8F2 under the dim layer and glass.
      worst: Color(0xFF33343C),
    ),
    (
      brightness: Brightness.light,
      label: Color(0xFF595440),
      info: Color(0xFF175D0F),
      warning: Color(0xFF7B3F17),
      error: Color(0xFF992536),
      text: Color(0xFF1F1F1F),
      accent: Color(0xFF644AC9),
      onAccent: Color(0xFFFFFBEB),
      // Behind a panel lies, at worst, #1F1F1F under the glass.
      worst: Color(0xFFCECBBE),
    ),
  ]) {
    group('the ${scheme.brightness.name} theme', () {
      final colors = {
        LogThreshold.debug: scheme.label,
        LogThreshold.info: scheme.info,
        LogThreshold.warning: scheme.warning,
        LogThreshold.error: scheme.error,
        LogThreshold.off: scheme.label,
      };

      for (final MapEntry(key: level, value: sentence) in sentences.entries) {
        testWidgets('writes the sentence of the console level ${level.name} in '
            'its color from the first frame, at 4.5:1 or more', (tester) async {
          await pumpPanel(
            tester,
            level,
            firstFrameOnly: true,
            brightness: scheme.brightness,
          );

          expect(colorOf(tester, sentence), colors[level]);
          expect(
            contrast(colorOf(tester, sentence), scheme.worst),
            greaterThan(4.5),
          );
        });
      }

      /// The five segments keep their colors, and their words stay readable.
      void expectSegmentsUnchanged(WidgetTester tester, LogThreshold chosen) {
        for (final level in LogThreshold.values) {
          final name =
              '${level.name[0].toUpperCase()}${level.name.substring(1)}';
          final word = tester.widget<Text>(
            find.descendant(of: levelSegment(name), matching: find.text(name)),
          );
          final isChosen = level == chosen;
          expect(
            word.style!.color,
            isChosen ? scheme.onAccent : scheme.text,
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
            isChosen ? scheme.accent : scheme.text.withValues(alpha: 0.08),
            reason: name,
          );
          expect(
            contrast(
              word.style!.color!,
              Color.alphaBlend(fill.color!, scheme.worst),
            ),
            greaterThanOrEqualTo(4.5),
            reason: name,
          );
        }
      }

      testWidgets(
        'changes the color together with the sentence of the console',
        (tester) async {
          final states = StreamController<SettingsState>();
          await pumpPanel(
            tester,
            LogThreshold.off,
            states: states.stream,
            brightness: scheme.brightness,
          );

          for (final MapEntry(key: level, value: sentence)
              in sentences.entries) {
            states.add(stateWith(level));
            await tester.pump();
            await tester.pump();

            expect(
              colorOf(tester, sentence),
              colors[level],
              reason: level.name,
            );
            expectSegmentsUnchanged(tester, level);
          }
          expect(
            contrast(colorOf(tester, 'Console log level'), scheme.worst),
            greaterThanOrEqualTo(4.5),
          );
        },
      );
    });
  }

  testWidgets('picks the pressed level for the console only', (tester) async {
    await pumpPanel(tester, LogThreshold.info);

    await pickLogLevel(tester, 'Warning');

    verify(() => cubit.selectConsoleLevel(LogThreshold.warning)).called(1);
    verifyNever(() => cubit.selectFileLevel(LogThreshold.warning));
  });

  testWidgets('names the group Console log level for a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpPanel(tester, LogThreshold.info);

    // The dialog and the group of levels.
    expect(find.bySemanticsLabel('Console log level'), findsNWidgets(2));
    expect(
      tester.getSemantics(levelSegment('Info')),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    handle.dispose();
  });
}
