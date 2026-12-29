import 'dart:io';

/// Shows the folder at [path] to the user.
typedef FolderOpener = Future<void> Function(String path);

/// Opens [path] in File Explorer; throws a [ProcessException] when it cannot
/// be run. The full path of `explorer.exe`: by its bare name Windows would run
/// a file of that name lying next to the app. The exit code is not read:
/// Explorer answers 1 also when it opens the folder.
Future<void> openFolderInExplorer(
  String path, {
  required String windowsFolder,
}) async {
  await Process.start('$windowsFolder\\explorer.exe', [
    path,
  ], mode: ProcessStartMode.detached);
}
