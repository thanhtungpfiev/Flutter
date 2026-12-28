import 'dart:convert';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:file/file.dart';

/// `bitcoin_ticker\local_store.json`, the one file of everything the app
/// remembers, and the one queue of its reads and writes. It knows no key:
/// each data source keeps its own.
///
/// Every failure is thrown as [CacheException], and the error behind it is
/// logged here.
class LocalStore {
  /// [localAppDataPath] is `%LOCALAPPDATA%`; when it is `null` every read
  /// and write throws [CacheException] instead of stopping the app.
  LocalStore({
    required FileSystem fileSystem,
    required String? localAppDataPath,
    required AppLogger logger,
  }) : _fileSystem = fileSystem,
       _localAppDataPath = localAppDataPath,
       _logger = logger;

  final FileSystem _fileSystem;
  final String? _localAppDataPath;
  final AppLogger _logger;

  static const _folderName = 'bitcoin_ticker';
  static const _fileName = 'local_store.json';

  static const _readFailed = CacheException(
    message: 'Could not read saved settings',
  );
  static const _saveFailed = CacheException(message: 'Could not save settings');

  /// Completes when the last queued action has finished.
  Future<void> _lastTurn = Future<void>.value();

  /// The saved values; empty when there is no file yet.
  Future<DataMap> read() => _inTurn(() async {
    try {
      final file = _storeFile(_requireRoot());
      // A missing file is found with `exists()`, not by exception type:
      // dart:io throws PathNotFoundException, MemoryFileSystem does not.
      if (!await file.exists()) return {};
      final json = _decodeObject(await file.readAsBytes());
      _logDone('Read');
      return json;
    } catch (e, stackTrace) {
      // Not JSON, IO error or anything unforeseen: the caller falls back to
      // its default, so the details only go to the log.
      _warn('read', e, stackTrace);
      throw _readFailed;
    }
  });

  /// One save in one turn: reads the file, applies [change] and writes the
  /// whole file back, so the other keys are kept.
  Future<void> update(void Function(DataMap json) change) => _inTurn(() async {
    try {
      final file = _storeFile(_requireRoot());
      final json = await _readForSave(file);
      change(json);
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(json), flush: true);
      _logDone('Saved');
    } catch (e, stackTrace) {
      _warn('save', e, stackTrace);
      throw _saveFailed;
    }
  });

  /// Runs [action] after every earlier one, so that two saves cannot undo
  /// each other and a read never meets a half written file. An action that
  /// fails does not stop the next.
  Future<T> _inTurn<T>(Future<T> Function() action) {
    final turn = _lastTurn.then((_) => action());
    _lastTurn = turn.then<void>((_) {}, onError: (Object _) {});
    return turn;
  }

  /// Damaged content counts as empty, so it never blocks the next save. An IO
  /// error is thrown instead: writing over a file that could not be read
  /// would drop every other key.
  Future<DataMap> _readForSave(File file) async {
    if (!await file.exists()) return {};
    // Bytes first: `readAsString` throws FileSystemException both for an IO
    // error and for content that is not UTF-8.
    final bytes = await file.readAsBytes();
    try {
      final json = _decodeObject(bytes);
      _logDone('Read');
      return json;
    } on FormatException catch (e, stackTrace) {
      // Not UTF-8 or not a JSON object.
      _warn('read', e, stackTrace);
      return {};
    }
  }

  /// Throws [FormatException] unless [bytes] are a JSON object in UTF-8.
  DataMap _decodeObject(List<int> bytes) {
    if (jsonDecode(utf8.decode(bytes)) case final DataMap json) return json;
    throw const FormatException('Not a JSON object');
  }

  String _requireRoot() =>
      _localAppDataPath ?? (throw StateError('LOCALAPPDATA is not set'));

  void _logDone(String action) =>
      _logger.log(LogLevel.debug, '$action $_fileName', forCaller: true);

  /// Logged here, where it is caught: whoever asked, the level is the same.
  void _warn(String action, Object error, StackTrace stackTrace) => _logger.log(
    LogLevel.warning,
    'Could not $action $_fileName',
    error: error,
    stackTrace: stackTrace,
    forCaller: true,
  );

  File _storeFile(String root) =>
      _fileSystem.file(_fileSystem.path.join(root, _folderName, _fileName));
}
