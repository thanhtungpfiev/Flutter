import 'package:bitcoin_ticker/core/platform/title_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/title_bar.dart';

void main() {
  Widget app(ThemeData theme, {Widget child = const SizedBox()}) => MaterialApp(
    theme: theme,
    themeAnimationStyle: AnimationStyle.noAnimation,
    home: TitleBarSync(child: child),
  );

  for (final brightness in Brightness.values) {
    testWidgets('asks for the brightness of the theme while the first frame is '
        'built: ${brightness.name}', (tester) async {
      final sent = recordTitleBar(tester);
      List<bool>? sentBeforeChild;

      await tester.pumpWidget(
        app(
          ThemeData(brightness: brightness),
          child: Builder(
            builder: (context) {
              sentBeforeChild ??= [...sent];
              return const SizedBox();
            },
          ),
        ),
      );

      expect(sentBeforeChild, [brightness == Brightness.dark]);
    });
  }

  testWidgets('asks once when the theme changes, not when it stays the same', (
    tester,
  ) async {
    final sent = recordTitleBar(tester);

    await tester.pumpWidget(app(ThemeData(brightness: Brightness.light)));
    await tester.pumpWidget(
      app(ThemeData(brightness: Brightness.light, splashColor: Colors.red)),
    );
    expect(sent, [false]);

    await tester.pumpWidget(app(ThemeData(brightness: Brightness.dark)));
    await tester.pumpWidget(app(ThemeData(brightness: Brightness.light)));

    expect(sent, [false, true, false]);
  });

  testWidgets('ignores a window that refuses', (tester) async {
    final sent = recordTitleBar(tester, refuses: true);

    await tester.pumpWidget(app(ThemeData(brightness: Brightness.light)));
    await tester.pump();
    await tester.pumpWidget(app(ThemeData(brightness: Brightness.dark)));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(sent, [false, true]);
  });

  testWidgets('ignores a window that does not listen', (tester) async {
    // No reply is what Windows gives when nothing listens on the channel. A
    // test frame with no handler at all never replies.
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'bitcoin_ticker/title_bar',
      (_) async => null,
    );

    await tester.pumpWidget(app(ThemeData(brightness: Brightness.light)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final sent = recordTitleBar(tester);

    await tester.pumpWidget(app(ThemeData(brightness: Brightness.dark)));

    expect(sent, [true]);
  });
}
