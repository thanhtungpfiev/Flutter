import 'dart:convert';
import 'dart:io' as io;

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

/// [logLines] without the location after each level.
List<String> bareLines(FileSystem fileSystem, String name) => [
  for (final line in logLines(fileSystem, name)) withoutLocation(line),
];

int logSize(FileSystem fileSystem, String name) =>
    fileSystem.file('$logFolder\\$name').lengthSync();

/// Puts a file of [bytes] zero bytes in the log folder.
void seedLog(FileSystem fileSystem, String name, [int bytes = 1]) {
  fileSystem.directory(logFolder).createSync(recursive: true);
  fileSystem.file('$logFolder\\$name').writeAsBytesSync(List.filled(bytes, 0));
}

/// [event] without the colors of the console (F17).
String withoutColor(String event) =>
    event.replaceAll(RegExp(r'\x1B\[\d+m'), '');

/// [log] without the location after the level of each event (F17).
String withoutLocation(String log) => log.replaceAllMapped(
  RegExp(
    r'^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3} [+-]\d{2}:\d{2} '
    r'(?:DEBUG|INFO|WARNING|ERROR) )\[[^\n]*?\.dart:\d+ [^\n]*?\] ',
    multiLine: true,
  ),
  (match) => match[1]!,
);

/// The 1-based number of the only line of the file at [path], relative to the
/// project, that holds [text]. With [after], of the first such line below the
/// line that holds [after].
int lineOf(String path, String text, {String? after}) {
  final from = after == null ? 0 : lineOf(path, after);
  final found = [
    for (final (index, line) in io.File(path).readAsLinesSync().indexed)
      if (index >= from && line.contains(text)) index + 1,
  ];
  expect(
    found,
    after == null ? hasLength(1) : isNotEmpty,
    reason: 'lines of $path holding "$text"',
  );
  return found.first;
}

/// Writes an `INFO` event from one place, so that the location of every such
/// line, and with it the size of the line, is the same.
void logInfo(AppLogger logger, String message) =>
    logger.log(LogLevel.info, message);

/// The size of an `INFO` line carrying [message] at GMT+7 and written by
/// [logInfo], measured on a real line.
int infoLineBytes(String message) {
  final printed = <String>[];
  logInfo(
    buildLogger(
      memoryDisk(),
      TestClock(),
      folderPath: null,
      console: printed.add,
    )..start(),
    '',
  );
  return utf8.encode('${withoutColor(printed.last)}$message\n').length;
}

/// The size of a first line of a file, which has no location, at GMT+7.
int headerLineBytes(String message) =>
    utf8.encode('2026-12-28 14:05:32.123 +07:00 INFO $message\n').length;
