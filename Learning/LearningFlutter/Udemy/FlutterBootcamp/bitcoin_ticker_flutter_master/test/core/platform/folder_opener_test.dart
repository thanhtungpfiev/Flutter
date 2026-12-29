import 'dart:io';

import 'package:bitcoin_ticker/core/platform/folder_opener.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Only the failure: a success opens a real window (ST-F16-01 step 2).
  test('throws a ProcessException when Explorer cannot be run', () async {
    final windows = Directory.systemTemp.createTempSync('no_explorer_');
    addTearDown(() => windows.deleteSync(recursive: true));

    await expectLater(
      openFolderInExplorer(windows.path, windowsFolder: windows.path),
      throwsA(isA<ProcessException>()),
    );
  });
}
