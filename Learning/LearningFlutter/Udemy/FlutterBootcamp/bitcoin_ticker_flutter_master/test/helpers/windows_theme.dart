import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The app mode of Windows (F14), given back when the test ends. A test frame
/// is in light mode until this is called. Calling it again in the middle of a
/// test, then `pump()`, is Windows changing the mode.
void setWindowsTheme(WidgetTester tester, Brightness brightness) {
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}
