import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:bitcoin_ticker/core/logging/log_entry.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';

/// How the writing goes: the name of the file written last, and whether the
/// latest write or the creation of the folder failed (F16). Without a folder to
/// write to, it cannot write.
typedef LogFileStatus = ({String? fileName, bool cannotWrite});

/// Writes queued events to the log files (F15): one turn at a time, each
/// opening, appending and closing the file.
///
/// The queue is not a chain of futures: a write that hangs would then hold
/// every later one.
class LogFileWriter {
  LogFileWriter({
    required FileSystem fileSystem,
    required String folderPath,
    required String appVersion,
    required LogTime Function() now,
    required Duration stuckAfter,
  }) : _fileSystem = fileSystem,
       _folderPath = folderPath,
       _appVersion = appVersion,
       _now = now,
       _stuckAfter = stuckAfter;

  final FileSystem _fileSystem;
  final String _folderPath;
  final String _appVersion;
  final LogTime Function() _now;
  final Duration _stuckAfter;

  static const maxTotalBytes = 50 * 1024 * 1024;
  static const _maxFileBytes = 10 * 1024 * 1024;
  static const _maxQueuedBytes = 10 * 1024 * 1024;
  static const _keptEarlierDays = 4;
  // Each hung turn holds an IO thread, which `local_store.json` needs too.
  static const _maxHungTurns = 3;
  static const _measureDeadline = Duration(seconds: 5);

  static final _fileName = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})_(\d{2})(\d{2})(\d{2})(?:-([1-9]\d*))?\.log$',
  );

  final Queue<LogEntry> _queue = ListQueue<LogEntry>();
  int _queuedBytes = 0;

  /// The "App started" event; there is one per run of the app.
  LogEntry? _started;

  /// The file being written.
  _CurrentFile? _file;

  /// The last file that certainly received events.
  String? _lastWrittenName;

  /// The size of all log files, as of the last listing and the writes since.
  int _totalBytes = 0;

  bool _writing = false;
  bool _lastTurnFailed = false;
  int _hungTurns = 0;

  /// Set while the clean up of a run that writes nothing waits for its turn.
  LogTime? _cleanUpAt;

  LogFileStatus _status = (fileName: null, cannotWrite: false);
  final _statusChanges = StreamController<LogFileStatus>.broadcast();

  /// The measuring that has not returned yet.
  Future<int?>? _measuring;

  LogFileStatus get fileStatus => _status;

  /// Only the changes: a line written makes the state of the settings panel
  /// change, which is a line of its own, so a repeat here would feed itself.
  Stream<LogFileStatus> get fileStatusChanges => _statusChanges.stream;

  /// The bytes of all log files; `null` when they cannot be read, or not
  /// within 5 seconds. While a read hangs no other is started.
  Future<int?> measureFiles() {
    final running = _measuring ??= _measure().whenComplete(
      () => _measuring = null,
    );
    return running.timeout(_measureDeadline, onTimeout: () => null);
  }

  Future<int?> _measure() async {
    try {
      // A missing folder holds nothing; a file in its place cannot be listed.
      final type = await _fileSystem.type(_folderPath);
      if (type == FileSystemEntityType.notFound) return 0;
      final logs = await _listLogs(_Turn());
      return logs.fold<int>(0, (sum, log) => sum + log.length);
    } catch (_) {
      return null;
    }
  }

  /// The folder of the logs, created when missing; `null` when it cannot be.
  Future<String?> prepareFolder() async {
    try {
      await _fileSystem.directory(_folderPath).create(recursive: true);
      return _folderPath;
    } catch (_) {
      _report((fileName: null, cannotWrite: true));
      return null;
    }
  }

  void _report(LogFileStatus status) {
    if (status == _status) return;
    _status = status;
    _statusChanges.add(status);
  }

  /// Queues the first line of the run; does nothing the second time.
  void start(LogTime at) {
    if (_started != null) return;
    final entry = LogEntry.appStarted(at, _appVersion);
    _started = entry;
    _enqueue(entry);
    _wake();
  }

  /// Deletes the logs that are too old without creating a file or a folder,
  /// for a run that starts with the log switched off.
  void cleanUp(LogTime at) {
    _cleanUpAt = at;
    _wake();
  }

  void add(LogEntry entry) {
    // A run that started switched off has no first line yet: it takes the
    // time of the first event written.
    if (_started == null) start(entry.time);
    _enqueue(entry);
    _wake();
  }

  void _enqueue(LogEntry entry) {
    _queue.addLast(entry);
    _queuedBytes += entry.bytes.length;
    if (_lastTurnFailed) _dropOldest();
  }

  /// While nothing can be written only the newest events are kept, and the
  /// first line of the run.
  void _dropOldest() {
    while (_queuedBytes > _maxQueuedBytes) {
      final started = _queue.first == _started ? _queue.removeFirst() : null;
      if (_queue.isNotEmpty) {
        _queuedBytes -= _queue.removeFirst().bytes.length;
      }
      if (started != null) _queue.addFirst(started);
      if (_queue.length <= (started == null ? 0 : 1)) return;
    }
  }

  void _wake() {
    if (!_writing) unawaited(_drain());
  }

  Future<void> _drain() async {
    _writing = true;
    while ((_cleanUpAt != null || _queue.isNotEmpty) &&
        _hungTurns < _maxHungTurns) {
      final turn = _Turn();
      final cleanUpAt = _cleanUpAt;
      _cleanUpAt = null;
      final done = cleanUpAt == null
          ? _run(turn)
          : _runCleanUp(turn, LogEntry.dayOf(cleanUpAt));
      try {
        await done.timeout(_stuckAfter);
        _lastTurnFailed = false;
        if (cleanUpAt == null) {
          _report((fileName: _file?.name, cannotWrite: false));
        }
      } on TimeoutException {
        _abandon(turn, done);
        if (cleanUpAt == null) _report((fileName: null, cannotWrite: true));
        // The events that came meanwhile have not been tried yet.
        if (cleanUpAt == null) break;
      } catch (_) {
        _putBack(turn);
        _report((fileName: null, cannotWrite: true));
        break;
      }
    }
    _writing = false;
  }

  Future<void> _runCleanUp(_Turn turn, String day) async {
    try {
      final logs = await _listLogs(turn);
      if (turn.abandoned) return;
      await _deleteOldDays(turn, logs, day);
    } catch (_) {
      // No folder yet, say. It must not stop the events that wait.
    }
  }

  void _putBack(_Turn turn) {
    for (final entry in turn.batch.reversed) {
      _queue.addFirst(entry);
      _queuedBytes += entry.bytes.length;
    }
    turn.batch.clear();
    _lastTurnFailed = true;
    _dropOldest();
  }

  /// Gives up on a turn that hangs: its file is not used again, and whatever
  /// it does later changes nothing here.
  void _abandon(_Turn turn, Future<void> done) {
    turn.abandoned = true;
    _file = null;
    _putBack(turn);
    _hungTurns++;
    void returned() {
      _hungTurns--;
      // Its write may have landed after all, unaccounted for: list the files
      // again before the next write.
      _totalBytes = maxTotalBytes;
    }

    unawaited(
      done.then<void>((_) => returned(), onError: (Object _) => returned()),
    );
  }

  /// Writes the pending events of one day that fit in one file. After every
  /// `await` an abandoned turn stops.
  Future<void> _run(_Turn turn) async {
    var file = _file;
    if (file != null) {
      final onDisk = _fileSystem.file(file.path);
      final exists = await onDisk.exists();
      if (turn.abandoned) return;
      if (!exists) {
        file = null;
      } else if (file.mayBeHalfWritten) {
        await _cutBack(onDisk, file.length);
        if (turn.abandoned) return;
        file.mayBeHalfWritten = false;
      }
    }
    if (_queue.isEmpty) return;
    final head = _queue.first;
    if (file != null &&
        (file.day != head.day ||
            (file.length > 0 &&
                file.length + head.bytes.length > _maxFileBytes))) {
      file = null;
    }
    if (file == null) {
      _file = null;
      file = await _openFile(turn, head);
      if (file == null) return;
      _file = file;
    }
    final bytes = _takeBatch(turn, file);
    if (bytes.isEmpty) return;
    if (_totalBytes + bytes.length > maxTotalBytes) {
      await _makeRoom(turn, bytes.length, keep: file.name);
      if (turn.abandoned) return;
      if (_totalBytes + bytes.length > maxTotalBytes) {
        throw FileSystemException('The log folder is full', _folderPath);
      }
    }
    try {
      await _fileSystem
          .file(file.path)
          .writeAsBytes(bytes, mode: FileMode.append);
    } catch (_) {
      file.mayBeHalfWritten = true;
      rethrow;
    }
    if (turn.abandoned) return;
    file.length += bytes.length;
    _totalBytes += bytes.length;
    _lastWrittenName = file.name;
    turn.batch.clear();
  }

  /// Takes from the queue what goes into [file] now, and returns its bytes,
  /// the first line included when the file is still empty.
  Uint8List _takeBatch(_Turn turn, _CurrentFile file) {
    final bytes = BytesBuilder(copy: false);
    if (_queue.isEmpty || _queue.first.day != file.day) {
      return bytes.takeBytes();
    }
    final previous = _lastWrittenName;
    if (file.length == 0 && _queue.first != _started && previous != null) {
      bytes.add(
        LogEntry(
          _queue.first.time,
          LogLevel.info,
          'App $_appVersion, continued from $previous',
        ).bytes,
      );
    }
    while (_queue.isNotEmpty && _queue.first.day == file.day) {
      var next = _queue.first.bytes;
      if (file.length + bytes.length + next.length > _maxFileBytes) {
        // Cut only what would not fit in any file.
        if (turn.batch.isNotEmpty || file.length > 0) break;
        next = _cut(next, _maxFileBytes - bytes.length);
      }
      bytes.add(next);
      final entry = _queue.removeFirst();
      turn.batch.add(entry);
      _queuedBytes -= entry.bytes.length;
    }
    return bytes.takeBytes();
  }

  /// The start of a line, marked as cut, in at most [max] bytes.
  static Uint8List _cut(Uint8List line, int max) {
    final mark = utf8.encode(' [truncated]\n');
    var end = max - mark.length;
    // Not inside a character: its later bytes all start with the bits 10.
    while (end > 0 && line[end] & 0xC0 == 0x80) {
      end--;
    }
    return Uint8List.fromList([...line.take(end), ...mark]);
  }

  Future<void> _cutBack(File file, int length) async {
    if (await file.length() <= length) return;
    final open = await file.open(mode: FileMode.append);
    try {
      await open.truncate(length);
    } finally {
      await open.close();
    }
  }

  /// Creates the next file and deletes the logs that are too old; `null` when
  /// the turn was abandoned meanwhile.
  Future<_CurrentFile?> _openFile(_Turn turn, LogEntry head) async {
    final folder = _fileSystem.directory(_folderPath);
    await folder.create(recursive: true);
    if (turn.abandoned) return null;
    final logs = await _listLogs(turn);
    if (turn.abandoned) return null;

    // Named after now, unless the event is of another day: then after the
    // event, so that name and content are of one day.
    var time = _now();
    if (LogEntry.dayOf(time) != head.day) time = head.time;
    final wall = time.wall;
    String two(int value) => '$value'.padLeft(2, '0');
    final clock = '${two(wall.hour)}${two(wall.minute)}${two(wall.second)}';

    await _deleteOldDays(turn, logs, head.day);
    if (turn.abandoned) return null;

    // Past the highest number, not into a gap: that keeps the order.
    var number = 1;
    for (final log in logs) {
      if (log.day == head.day && log.clock == clock && log.number >= number) {
        number = log.number + 1;
      }
    }
    while (true) {
      final suffix = number == 1 ? '' : '-$number';
      final name = '${head.day}_$clock$suffix.log';
      final path = _fileSystem.path.join(_folderPath, name);
      final created = await _createNew(path);
      if (turn.abandoned) return null;
      if (created) {
        _totalBytes = logs.fold(0, (sum, log) => sum + log.length);
        return _CurrentFile(path: path, name: name, day: head.day);
      }
      number++;
    }
  }

  /// Creates [path] only if nothing is there, so that two windows of the app
  /// never share a file. `package:file` 7.0.1 ignores `exclusive`, hence
  /// `dart:io` on the real disk, and elsewhere no `await` between the check
  /// and the creation.
  Future<bool> _createNew(String path) async {
    if (_fileSystem is LocalFileSystem) {
      try {
        await io.File(path).create(exclusive: true);
        return true;
      } on io.PathExistsException {
        return false;
      }
    }
    final file = _fileSystem.file(path);
    if (file.existsSync()) return false;
    file.createSync();
    return true;
  }

  /// The files named exactly like a log, oldest first.
  Future<List<_LogFile>> _listLogs(_Turn turn) async {
    final entities = await _fileSystem
        .directory(_folderPath)
        .list(followLinks: false)
        .toList();
    final logs = <_LogFile>[];
    for (final entity in entities) {
      if (turn.abandoned) break;
      if (entity is! File) continue;
      final match = _fileName.firstMatch(entity.basename);
      if (match == null) continue;
      // Too many digits for an `int` is not a name of the app either.
      final number = match[7] == null ? 1 : int.tryParse(match[7]!);
      if (number == null || (match[7] != null && number < 2)) continue;
      final parts = [for (var i = 1; i <= 6; i++) int.parse(match[i]!)];
      final date = DateTime.utc(
        parts[0],
        parts[1],
        parts[2],
        parts[3],
        parts[4],
        parts[5],
      );
      // `DateTime` rolls a month of 13 or an hour of 25 over.
      final read = [
        date.year,
        date.month,
        date.day,
        date.hour,
        date.minute,
        date.second,
      ];
      if (Iterable<int>.generate(6).any((i) => read[i] != parts[i])) continue;
      final int length;
      try {
        length = await entity.length();
      } on FileSystemException {
        // Another window of the app has just deleted it.
        continue;
      }
      logs.add(
        _LogFile(
          file: entity,
          day: '${match[1]}-${match[2]}-${match[3]}',
          clock: '${match[4]}${match[5]}${match[6]}',
          number: number,
          length: length,
        ),
      );
    }
    return logs..sort(_LogFile.compare);
  }

  /// Keeps [day] and the four latest days with logs before it; later days,
  /// left by a clock that was wrong, stay. Removes what it deletes from
  /// [logs].
  Future<void> _deleteOldDays(
    _Turn turn,
    List<_LogFile> logs,
    String day,
  ) async {
    final earlier = {
      for (final log in logs)
        if (log.day.compareTo(day) < 0) log.day,
    }.toList()..sort();
    if (earlier.length <= _keptEarlierDays) return;
    final oldestKept = earlier[earlier.length - _keptEarlierDays];
    for (final log in List.of(logs)) {
      if (log.day.compareTo(oldestKept) >= 0) continue;
      if (await _delete(log)) logs.remove(log);
      if (turn.abandoned) return;
    }
  }

  /// Deletes the oldest files, never [keep], until [bytes] more fit.
  Future<void> _makeRoom(_Turn turn, int bytes, {required String keep}) async {
    final logs = await _listLogs(turn);
    if (turn.abandoned) return;
    var total = logs.fold(0, (sum, log) => sum + log.length);
    for (final log in logs) {
      if (total + bytes <= maxTotalBytes) break;
      if (log.file.basename == keep) continue;
      if (await _delete(log)) total -= log.length;
      if (turn.abandoned) return;
    }
    _totalBytes = total;
  }

  Future<bool> _delete(_LogFile log) async {
    try {
      await log.file.delete();
      return true;
    } catch (_) {
      // Held by another program, say: the next oldest goes instead.
      return false;
    }
  }
}

class _Turn {
  bool abandoned = false;

  /// The events taken from the queue and not yet in the file.
  final batch = <LogEntry>[];
}

class _CurrentFile {
  _CurrentFile({required this.path, required this.name, required this.day});

  final String path;
  final String name;
  final String day;

  /// The bytes that certainly are in the file.
  int length = 0;
  bool mayBeHalfWritten = false;
}

class _LogFile {
  _LogFile({
    required this.file,
    required this.day,
    required this.clock,
    required this.number,
    required this.length,
  });

  final File file;
  final String day;
  final String clock;
  final int number;
  final int length;

  /// By day, time and number, so that `-10` is newer than `-9`.
  static int compare(_LogFile a, _LogFile b) {
    var order = a.day.compareTo(b.day);
    if (order == 0) order = a.clock.compareTo(b.clock);
    return order != 0 ? order : a.number.compareTo(b.number);
  }
}
