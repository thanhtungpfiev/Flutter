import 'package:bitcoin_ticker/core/ui/app_theme.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/panel_frame.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/theme_picker.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/segoe_ui.dart';
import '../../../../helpers/settings_panel.dart';

// Written here, not read from the app.
const schemes = [
  (
    brightness: Brightness.dark,
    accent: Color(0xFFBD93F9),
    onAccent: Color(0xFF21222C),
    text: Color(0xFFF8F8F2),
  ),
  (
    brightness: Brightness.light,
    accent: Color(0xFF644AC9),
    onAccent: Color(0xFFFFFBEB),
    text: Color(0xFF1F1F1F),
  ),
];

const names = ['System', 'Light', 'Dark'];

void main() {
  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  late List<ThemeChoice> picked;

  setUpAll(loadSegoeUi);
  setUp(() => picked = []);

  Future<void> pumpPicker(
    WidgetTester tester, {
    ThemeChoice selected = ThemeChoice.system,
    double width = 540,
    double height = 470,
    double textScale = 1,
    bool isSmall = false,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view
      ..physicalSize = Size(width, height)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(brightness),
        home: Scaffold(
          body: Center(
            child: PanelFrame(
              title: 'Settings',
              isSmall: isSmall,
              showsRing: true,
              onClosed: () {},
              children: [
                ThemePicker(
                  selected: selected,
                  isSmall: isSmall,
                  showsRing: true,
                  onSelected: picked.add,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  Material fillOf(WidgetTester tester, String name) => tester.widget<Material>(
    find
        .ancestor(of: themeSegment(name), matching: find.byType(Material))
        .first,
  );

  group('F14 theme switch', () {
    testWidgets('shows an icon and a name in each of three segments', (
      tester,
    ) async {
      await pumpPicker(tester);

      expect(find.text('Theme'), findsOneWidget);
      for (final (name, icon) in const [
        ('System', Icons.desktop_windows_outlined),
        ('Light', Icons.light_mode_outlined),
        ('Dark', Icons.dark_mode_outlined),
      ]) {
        expect(themeSegment(name), findsOneWidget, reason: name);
        final sign = find.descendant(
          of: themeSegment(name),
          matching: find.byIcon(icon),
        );
        expect(tester.getSize(sign), const Size.square(18), reason: name);
        final word = tester.getRect(find.text(name));
        expect(word.left - tester.getRect(sign).right, 8, reason: name);
      }
      expect(tester.getSize(themeSegment('System')).height, 44);
      expect(tester.getSize(themeSegment('System')).width, closeTo(155, 0.5));
    }, variant: windows);

    for (final scheme in schemes) {
      testWidgets('fills only the selected one, ${scheme.brightness.name}', (
        tester,
      ) async {
        for (final choice in ThemeChoice.values) {
          await tester.pumpWidget(const SizedBox());
          await pumpPicker(
            tester,
            selected: choice,
            brightness: scheme.brightness,
          );

          for (final (index, name) in names.indexed) {
            final isSelected = index == choice.index;
            final content = isSelected ? scheme.onAccent : scheme.text;
            expect(
              fillOf(tester, name).color,
              isSelected ? scheme.accent : scheme.text.withValues(alpha: 0.08),
              reason: name,
            );
            expect(
              tester.widget<Text>(find.text(name)).style!.color,
              content,
              reason: name,
            );
            expect(
              tester
                  .widget<Icon>(
                    find.descendant(
                      of: themeSegment(name),
                      matching: find.byType(Icon),
                    ),
                  )
                  .color,
              content,
              reason: name,
            );
          }
        }
      }, variant: windows);
    }

    testWidgets('calls onSelected for a click, Enter, numpad Enter and Space, '
        'not for an arrow', (tester) async {
      await pumpPicker(tester);

      await pickTheme(tester, 'Dark');
      expect(picked, [ThemeChoice.dark]);

      picked.clear();
      await tabTo(tester, themeSegment('System'));
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(picked, isEmpty);
      expect(holdsFocus(tester, themeSegment('Light')), isTrue);

      for (final key in [
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.numpadEnter,
        LogicalKeyboardKey.space,
      ]) {
        // The test simulator has no Windows code for the keypad Enter.
        await tester.sendKeyEvent(key, platform: 'linux');
        await tester.pump();
      }
      expect(picked, List.filled(3, ThemeChoice.light));
      expect(holdsFocus(tester, themeSegment('Light')), isTrue);
    }, variant: windows);

    testWidgets('stops at both ends', (tester) async {
      await pumpPicker(tester);
      await tabTo(tester, themeSegment('System'));

      for (final (key, name) in [
        (LogicalKeyboardKey.arrowLeft, 'System'),
        (LogicalKeyboardKey.arrowUp, 'System'),
        (LogicalKeyboardKey.arrowDown, 'Light'),
        (LogicalKeyboardKey.arrowRight, 'Dark'),
        (LogicalKeyboardKey.arrowRight, 'Dark'),
        (LogicalKeyboardKey.arrowDown, 'Dark'),
      ]) {
        await press(tester, key);
        expect(holdsFocus(tester, themeSegment(name)), isTrue, reason: name);
      }
      expect(picked, isEmpty);
    }, variant: windows);

    testWidgets('is a named group of choices, not buttons', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPicker(tester, selected: ThemeChoice.light);

      // The group carries the name; the written label is not read again.
      expect(find.bySemanticsLabel('Theme'), findsOneWidget);
      for (final name in names) {
        expect(
          tester.getSemantics(themeSegment(name)),
          isSemantics(
            label: name,
            isInMutuallyExclusiveGroup: true,
            hasCheckedState: true,
            isChecked: name == 'Light',
            isButton: false,
          ),
          reason: name,
        );
      }
      handle.dispose();
    }, variant: windows);

    for (final width in [350.0, 540.0, 700.0, 800.0, 1264.0]) {
      testWidgets('puts two in a row from 157% at 350 px, never at 540 px up '
          'to 225%, at ${width.toInt()} px', (tester) async {
        for (final textScale in [1.0, 1.56, 1.57, 2.0, 2.25]) {
          await tester.pumpWidget(const SizedBox());
          await pumpPicker(
            tester,
            width: width,
            height: 720,
            textScale: textScale,
            isSmall: width < 540,
          );

          final reason = '$width at $textScale';
          expect(tester.takeException(), isNull, reason: reason);
          double top(String name) => tester.getRect(themeSegment(name)).top;
          final isStacked = width < 540 && textScale >= 1.57;
          expect(top('Light'), top('System'), reason: reason);
          expect(
            top('Dark'),
            isStacked ? greaterThan(top('System')) : top('System'),
            reason: reason,
          );
          expect(
            tester.getSize(themeSegment('Dark')).width,
            tester.getSize(themeSegment('System')).width,
            reason: reason,
          );
          for (final name in ['Theme', ...names]) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.text(name),
            );
            final lines = paragraph.getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: name.length),
            );
            expect(
              {for (final box in lines) box.top},
              hasLength(1),
              reason: '$name $reason',
            );
            expect(
              paragraph.size.width,
              greaterThanOrEqualTo(
                paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
              ),
              reason: '$name $reason',
            );
          }
        }
      }, variant: windows);
    }
  });
}
