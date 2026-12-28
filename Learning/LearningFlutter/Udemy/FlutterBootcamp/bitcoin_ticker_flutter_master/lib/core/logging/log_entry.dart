import 'dart:convert';
import 'dart:typed_data';

/// How serious an event is, from the least serious up.
enum LogLevel { debug, info, warning, error }

/// A moment as the log writes it: [wall] is what the machine's clock shows,
/// held in a UTC `DateTime`, and [gmtOffset] how far that is ahead of GMT.
typedef LogTime = ({DateTime wall, Duration gmtOffset});

/// One event, already turned into the UTF-8 bytes written to the file.
class LogEntry {
  LogEntry(this.time, LogLevel level, String text)
    : bytes = utf8.encode(
        '${_stamp(time)} ${level.name.toUpperCase()} $text\n',
      );

  final LogTime time;
  final Uint8List bytes;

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
