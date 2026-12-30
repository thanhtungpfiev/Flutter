import 'package:bitcoin_ticker/features/settings/presentation/widgets/console_level_panel.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/log_level_picker.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_button.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_panel.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/theme_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The gear at the top right of the screen.
final Finder settingsButton = find.byType(SettingsButton);
final Finder settingsPanel = find.byType(SettingsPanel);
final Finder consoleLevelPanel = find.byType(ConsoleLevelPanel);

/// The segment of level [name] in the open panel.
Finder levelSegment(String name) => find.descendant(
  of: find.byType(LogLevelPicker),
  matching: find.widgetWithText(InkWell, name),
);

/// The segment of theme [name] in the open `Settings` panel.
Finder themeSegment(String name) => find.descendant(
  of: find.byType(ThemePicker),
  matching: find.widgetWithText(InkWell, name),
);

final Finder openFolderButton = find.widgetWithText(
  TextButton,
  'Open log folder',
);

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(settingsButton);
  await tester.pump();
}

/// Picks [name] in the open panel.
Future<void> pickLogLevel(WidgetTester tester, String name) async {
  await tester.tap(levelSegment(name));
  await tester.pump();
}

/// Picks the theme [name] in the open panel.
Future<void> pickTheme(WidgetTester tester, String name) async {
  await tester.tap(themeSegment(name));
  await tester.pump();
}

Future<void> pressConsoleShortcut(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

/// Whether the focus is on [target] or inside it.
bool holdsFocus(WidgetTester tester, Finder target) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null || target.evaluate().isEmpty) return false;
  final element = tester.element(target);
  var found = focused == element;
  focused.visitAncestorElements((ancestor) {
    found = found || ancestor == element;
    return !found;
  });
  return found;
}

/// Presses Tab until [target] has the focus. Of the segments only the selected
/// one is a stop.
Future<void> tabTo(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 10 && !holdsFocus(tester, target); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
  expect(holdsFocus(tester, target), isTrue, reason: 'Tab to $target');
}
