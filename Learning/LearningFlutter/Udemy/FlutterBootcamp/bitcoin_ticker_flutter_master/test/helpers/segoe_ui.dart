import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the machine's Segoe UI in the three weights the app draws with, as
/// one family: the engine picks the file by the weight written in the font.
/// With the regular file alone, bold text is measured narrower than Windows
/// draws it and width tests pass falsely (docs/TESTING.md section 3).
Future<void> loadSegoeUi() async {
  final windir = Platform.environment['WINDIR'];
  if (windir == null || windir.isEmpty) {
    fail(
      'WINDIR is not set; layout tests load Segoe UI from its Fonts folder.',
    );
  }
  final loader = FontLoader('Segoe UI');
  for (final name in ['segoeui.ttf', 'seguisb.ttf', 'segoeuib.ttf']) {
    final path = '$windir\\Fonts\\$name';
    final file = File(path);
    if (!file.existsSync()) {
      fail('Segoe UI not found at $path; layout tests measure with it.');
    }
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}
