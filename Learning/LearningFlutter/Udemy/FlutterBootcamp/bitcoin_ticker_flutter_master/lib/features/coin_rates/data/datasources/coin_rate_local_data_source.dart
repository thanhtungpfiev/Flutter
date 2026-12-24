import 'dart:convert';

import 'package:bitcoin_ticker/core/error/exceptions.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:file/file.dart';

/// Data saved on this machine. Every failure is thrown as [CacheException].
abstract interface class CoinRateLocalDataSource {
  /// `null` when nothing usable is saved.
  Future<String?> getSelectedCurrency();

  Future<void> saveSelectedCurrency(String currency);
}

class CoinRateLocalDataSourceImpl implements CoinRateLocalDataSource {
  /// [localAppDataPath] is `%LOCALAPPDATA%`; when it is `null` every read
  /// and write throws [CacheException] instead of stopping the app.
  const CoinRateLocalDataSourceImpl({
    required FileSystem fileSystem,
    required String? localAppDataPath,
  }) : _fileSystem = fileSystem,
       _localAppDataPath = localAppDataPath;

  final FileSystem _fileSystem;
  final String? _localAppDataPath;

  static const _folderName = 'bitcoin_ticker';
  static const _fileName = 'local_store.json';
  static const _selectedCurrencyKey = 'selected_currency';

  static const _readFailed = CacheException(
    message: 'Could not read saved settings',
  );
  static const _saveFailed = CacheException(message: 'Could not save settings');

  @override
  Future<String?> getSelectedCurrency() async {
    final root = _localAppDataPath;
    if (root == null) throw _readFailed;
    try {
      final file = _storeFile(root);
      // A missing file is found with `exists()`, not by exception type:
      // dart:io throws PathNotFoundException, MemoryFileSystem does not.
      if (!await file.exists()) return null;
      if (jsonDecode(await file.readAsString()) case final DataMap json) {
        return switch (json[_selectedCurrencyKey]) {
          final String currency => currency,
          _ => null,
        };
      }
    } catch (_) {
      // Not JSON, IO error or anything unforeseen: the caller falls back to
      // the default currency, so the details are not needed.
    }
    throw _readFailed;
  }

  @override
  Future<void> saveSelectedCurrency(String currency) async {
    final root = _localAppDataPath;
    if (root == null) throw _saveFailed;
    try {
      final file = _storeFile(root);
      await file.parent.create(recursive: true);
      // Overwrites the whole file without reading it first, so a damaged
      // file never blocks the next save. Fine while there is a single key.
      await file.writeAsString(
        jsonEncode({_selectedCurrencyKey: currency}),
        flush: true,
      );
    } catch (_) {
      throw _saveFailed;
    }
  }

  File _storeFile(String root) =>
      _fileSystem.file(_fileSystem.path.join(root, _folderName, _fileName));
}
