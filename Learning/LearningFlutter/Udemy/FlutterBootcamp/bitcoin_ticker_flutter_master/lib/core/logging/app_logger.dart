import 'dart:convert';

import 'package:bitcoin_ticker/core/logging/log_entry.dart';
import 'package:bitcoin_ticker/core/logging/log_file_writer.dart';
import 'package:bitcoin_ticker/core/utils/gmt_offset.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:file/file.dart';

export 'log_entry.dart' show LogLevel;

/// The diagnostic log (F15). Both calls only queue: they never throw and give
/// nothing to wait for, so the app behaves the same whatever the disk does.
class AppLogger {
  /// [folderPath] is the folder of the log files; with `null` nothing is
  /// logged. [localAppDataPath] holds the Windows user name, so it is written
  /// as `%LOCALAPPDATA%`.
  AppLogger({
    required FileSystem fileSystem,
    required String? folderPath,
    required String? localAppDataPath,
    required String appVersion,
    required Clock now,
    Duration Function(DateTime time) gmtOffsetAt = machineGmtOffsetAt,
    Duration stuckAfter = const Duration(seconds: 30),
  }) : _now = now,
       _gmtOffsetAt = gmtOffsetAt,
       _privatePath = _patternOf(localAppDataPath) {
    if (folderPath == null) return;
    _writer = LogFileWriter(
      fileSystem: fileSystem,
      folderPath: folderPath,
      appVersion: appVersion,
      now: _time,
      stuckAfter: stuckAfter,
    );
  }

  final Clock _now;
  final Duration Function(DateTime time) _gmtOffsetAt;
  final RegExp? _privatePath;
  LogFileWriter? _writer;

  /// Says that the app has just been opened.
  void start() {
    try {
      _writer?.start(_time());
    } catch (_) {
      // A log that fails must not be noticed.
    }
  }

  void log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final writer = _writer;
    if (writer == null || level.index < LogLevel.info.index) return;
    try {
      final time = _time();
      // One line, so that the stack trace sits right under it and text from
      // outside cannot pass for a line of the log.
      var text = error == null
          ? message
          : '$message: ${error.runtimeType}: ${_textOf(error)}';
      text = text.replaceAll(RegExp(r'[\r\n]+'), ' ');
      final trace = stackTrace?.toString().trimRight() ?? '';
      if (trace.isNotEmpty) text = '$text\n$trace';
      final privatePath = _privatePath;
      if (privatePath != null) {
        text = text.replaceAll(privatePath, '%LOCALAPPDATA%');
      }
      writer.add(LogEntry(time, level, text));
    } catch (_) {
      // For example the error's own `toString()` throws.
    }
  }

  /// A `FormatException` prints part of what it was reading, which may hold
  /// prices, so only what went wrong and where is kept.
  static String _textOf(Object error) => error is FormatException
      ? '${FormatException(error.message, null, error.offset)}'
      : '$error';

  LogTime _time() {
    final now = _now().toUtc();
    final offset = _gmtOffsetAt(now);
    return (wall: now.add(offset), gmtOffset: offset);
  }

  /// Matches [path] however an error text or a stack trace may write it: with
  /// either separator, single, doubled or `%XX` encoded, in any case, and with
  /// any character outside ASCII letters and digits as `%XX` of its UTF-8.
  static RegExp? _patternOf(String? path) {
    final parts = [
      for (final part in (path ?? '').split(RegExp(r'[\\/]')))
        if (part.isNotEmpty) part,
    ];
    if (parts.isEmpty) return null;
    final plain = RegExp(r'[A-Za-z0-9]');
    String character(int rune) {
      final char = String.fromCharCode(rune);
      if (plain.hasMatch(char)) return char;
      final encoded = [
        for (final byte in utf8.encode(char))
          '%${byte.toRadixString(16).padLeft(2, '0')}',
      ].join();
      return '(?:${RegExp.escape(char)}|$encoded)';
    }

    return RegExp(
      [
        for (final part in parts) part.runes.map(character).join(),
      ].join(r'(?:\\|/|%5C|%2F)+'),
      caseSensitive: false,
      unicode: true,
    );
  }
}
