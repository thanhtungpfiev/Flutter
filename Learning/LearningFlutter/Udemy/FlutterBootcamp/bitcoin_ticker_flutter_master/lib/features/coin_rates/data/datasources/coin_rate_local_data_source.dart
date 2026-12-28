import 'dart:convert';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/coin_rates/data/models/coin_rates_snapshot_model.dart';
import 'package:file/file.dart';

/// Data saved on this machine. Every failure is thrown as [CacheException],
/// and the implementation logs the error behind it.
abstract interface class CoinRateLocalDataSource {
  /// `null` when nothing usable is saved.
  Future<String?> getSelectedCurrency();

  Future<void> saveSelectedCurrency(String currency);

  /// `null` when nothing usable is saved for [currency].
  Future<CoinRatesSnapshotModel?> getSavedRates({
    required List<String> cryptos,
    required String currency,
  });

  Future<void> saveRates(
    CoinRatesSnapshotModel snapshot, {
    required String currency,
  });
}

class CoinRateLocalDataSourceImpl implements CoinRateLocalDataSource {
  /// [localAppDataPath] is `%LOCALAPPDATA%`; when it is `null` every read
  /// and write throws [CacheException] instead of stopping the app.
  CoinRateLocalDataSourceImpl({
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
  static const _selectedCurrencyKey = 'selected_currency';
  static const _ratesKey = 'rates';

  static const _readFailed = CacheException(
    message: 'Could not read saved settings',
  );
  static const _saveFailed = CacheException(message: 'Could not save settings');

  /// Completes when the last queued action has finished.
  Future<void> _lastTurn = Future<void>.value();

  @override
  Future<String?> getSelectedCurrency() => _inTurn(() async {
    final json = await _readStore();
    return switch (json[_selectedCurrencyKey]) {
      final String currency => currency,
      _ => null,
    };
  });

  @override
  Future<void> saveSelectedCurrency(String currency) => _inTurn(
    () => _updateStore((json) => json[_selectedCurrencyKey] = currency),
  );

  @override
  Future<CoinRatesSnapshotModel?> getSavedRates({
    required List<String> cryptos,
    required String currency,
  }) => _inTurn(() async {
    final json = await _readStore();
    final rates = json[_ratesKey];
    if (rates is! DataMap) return null;
    return CoinRatesSnapshotModel.tryFromJson(
      rates[currency],
      cryptos: cryptos,
      currency: currency,
    );
  });

  @override
  Future<void> saveRates(
    CoinRatesSnapshotModel snapshot, {
    required String currency,
  }) => _inTurn(
    () => _updateStore((json) {
      final rates = json[_ratesKey];
      json[_ratesKey] = <String, dynamic>{
        if (rates is DataMap) ...rates,
        currency: snapshot.toJson(),
      };
    }),
  );

  /// Runs [action] after every earlier one, so that two saves cannot undo
  /// each other and a read never meets a half written file. An action that
  /// fails does not stop the next.
  Future<T> _inTurn<T>(Future<T> Function() action) {
    final turn = _lastTurn.then((_) => action());
    _lastTurn = turn.then<void>((_) {}, onError: (Object _) {});
    return turn;
  }

  /// The saved values; empty when there is no file yet.
  Future<DataMap> _readStore() async {
    try {
      final root = _requireRoot();
      final file = _storeFile(root);
      // A missing file is found with `exists()`, not by exception type:
      // dart:io throws PathNotFoundException, MemoryFileSystem does not.
      if (!await file.exists()) return {};
      return _decodeObject(await file.readAsBytes());
    } catch (e, stackTrace) {
      // Not JSON, IO error or anything unforeseen: the caller falls back to
      // its default, so the details only go to the log.
      _warn('read', e, stackTrace);
      throw _readFailed;
    }
  }

  /// One save: reads the file, applies [change] and writes the whole file
  /// back, so the other keys are kept.
  Future<void> _updateStore(void Function(DataMap json) change) async {
    try {
      final root = _requireRoot();
      final file = _storeFile(root);
      final json = await _readForSave(file);
      change(json);
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(json), flush: true);
    } catch (e, stackTrace) {
      _warn('save', e, stackTrace);
      throw _saveFailed;
    }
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
      return _decodeObject(bytes);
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

  /// Logged here, where it is caught: whoever asked, the level is the same.
  void _warn(String action, Object error, StackTrace stackTrace) => _logger.log(
    LogLevel.warning,
    'Could not $action $_fileName',
    error: error,
    stackTrace: stackTrace,
  );

  File _storeFile(String root) =>
      _fileSystem.file(_fileSystem.path.join(root, _folderName, _fileName));
}
