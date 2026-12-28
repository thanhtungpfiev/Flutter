import 'dart:convert';
import 'dart:typed_data';

/// How serious an event is, from the least serious up.
enum LogLevel { debug, info, warning, error }

/// A moment as the log writes it: [wall] is what the machine's clock shows,
/// held in a UTC `DateTime`, and [gmtOffset] how far that is ahead of GMT.
typedef LogTime = ({DateTime wall, Duration gmtOffset});

/// One event, already turned into the UTF-8 bytes written to the file.
class LogEntry {
  LogEntry(this.time, this.level, String text)
    : bytes = utf8.encode(
        '${_stamp(time)} ${level.name.toUpperCase()} $text\n',
      );

  /// The first line of a run, the same for the file and the console.
  LogEntry.appStarted(LogTime time, String appVersion)
    : this(time, LogLevel.info, 'App $appVersion started');

  final LogTime time;
  final LogLevel level;
  final Uint8List bytes;

  /// The whole event without its last newline. Decoded on demand, so that a
  /// queued event is not held twice.
  String get text =>
      utf8.decode(Uint8List.sublistView(bytes, 0, bytes.length - 1));

  String get day => dayOf(time);

  /// The day of the machine's clock, `YYYY-MM-DD`.
  static String dayOf(LogTime time) {
    final wall = time.wall;
    return '${'${wall.year}'.padLeft(4, '0')}-${_two(wall.month)}-'
        '${_two(wall.day)}';
  }

  static String _two(int value) => '$value'.padLeft(2, '0');

  static String _stamp(LogTime time) {
    final wall = time.wall;
    final minutes = time.gmtOffset.inMinutes.abs();
    final sign = time.gmtOffset.isNegative ? '-' : '+';
    return '${dayOf(time)} ${_two(wall.hour)}:${_two(wall.minute)}:'
        '${_two(wall.second)}.${'${wall.millisecond}'.padLeft(3, '0')} '
        '$sign${_two(minutes ~/ 60)}:${_two(minutes % 60)}';
  }
}
