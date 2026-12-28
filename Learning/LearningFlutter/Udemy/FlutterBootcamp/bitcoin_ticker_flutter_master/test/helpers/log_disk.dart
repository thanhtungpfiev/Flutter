import 'dart:convert';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shared setup of the log tests: a fake disk and a clock the test moves.
const localAppData = r'C:\Users\An\AppData\Local';
const logFolder = r'C:\Users\An\AppData\Local\bitcoin_ticker\logs';
const version = '1.3.0+4';
const tenMb = 10 * 1024 * 1024;

/// 14:05:32.123 on 28 December 2026 at GMT+7.
final startTime = DateTime.utc(2026, 12, 28, 7, 5, 32, 123);

MemoryFileSystem memoryDisk() =>
    MemoryFileSystem(style: FileSystemStyle.windows);

class TestClock {
  DateTime now = startTime;
  Duration offset = const Duration(hours: 7);
}

AppLogger buildLogger(
  FileSystem fileSystem,
  TestClock clock, {
  String? folderPath = logFolder,
  String? localAppDataPath = localAppData,
  void Function(String event)? console,
}) => AppLogger(
  fileSystem: fileSystem,
  folderPath: folderPath,
  localAppDataPath: localAppDataPath,
  appVersion: version,
  now: () => clock.now,
  gmtOffsetAt: (_) => clock.offset,
  console: console,
);

/// Gives the writer's turns time to finish on the fake disk.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

/// The names in the log folder, sorted; empty when there is no folder.
List<String> logNames(FileSystem fileSystem) {
  final folder = fileSystem.directory(logFolder);
  if (!folder.existsSync()) return [];
  return [for (final entity in folder.listSync()) entity.basename]..sort();
}

String readLog(FileSystem fileSystem, String name) =>
    utf8.decode(fileSystem.file('$logFolder\\$name').readAsBytesSync());

List<String> logLines(FileSystem fileSystem, String name) =>
    const LineSplitter().convert(readLog(fileSystem, name));

int logSize(FileSystem fileSystem, String name) =>
    fileSystem.file('$logFolder\\$name').lengthSync();

/// Puts a file of [bytes] zero bytes in the log folder.
void seedLog(FileSystem fileSystem, String name, [int bytes = 1]) {
  fileSystem.directory(logFolder).createSync(recursive: true);
  fileSystem.file('$logFolder\\$name').writeAsBytesSync(List.filled(bytes, 0));
}

/// The size of an `INFO` line carrying [message] at GMT+7.
int infoLineBytes(String message) =>
    '2026-12-28 14:05:32.123 +07:00 INFO '.length +
    utf8.encode(message).length +
    1;
