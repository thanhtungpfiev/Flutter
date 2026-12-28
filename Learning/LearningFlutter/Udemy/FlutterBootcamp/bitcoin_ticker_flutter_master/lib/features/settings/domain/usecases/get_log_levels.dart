import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/log_threshold.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:fpdart/fpdart.dart';

/// The levels the app starts the log with. Never returns `Left`: a level of
/// which nothing usable is saved, or that cannot be read, is `Info`.
class GetLogLevels implements UseCase<LogLevels, NoParams> {
  const GetLogLevels(this._repository);

  final SettingsRepository _repository;

  @override
  ResultFuture<LogLevels> call(NoParams params) async {
    final saved = (await _repository.getLogLevels()).toNullable();
    return Right((
      file: saved?.file ?? defaultLogLevels.file,
      console: saved?.console ?? defaultLogLevels.console,
    ));
  }
}
