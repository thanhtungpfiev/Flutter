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

  Future<void> pumpPanel(WidgetTester tester, LogThreshold level) async {
    cubit = MockSettingsCubit();
    whenListen(
      cubit,
      const Stream<SettingsState>.empty(),
      initialState: SettingsState(
        fileLevel: LogThreshold.debug,
        consoleLevel: level,
        fileStatus: (fileName: null, cannotWrite: false),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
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
    await tester.pump();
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
