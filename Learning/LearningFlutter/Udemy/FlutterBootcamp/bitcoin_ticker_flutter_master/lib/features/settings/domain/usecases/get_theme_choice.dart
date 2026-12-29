import 'package:bitcoin_ticker/core/usecase/usecase.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/core/utils/typedefs.dart';
import 'package:bitcoin_ticker/features/settings/domain/repositories/settings_repository.dart';
import 'package:fpdart/fpdart.dart';

/// The theme the user picked. Never returns `Left`: when nothing usable is
/// saved, or it cannot be read, it is `System`.
class GetThemeChoice implements UseCase<ThemeChoice, NoParams> {
  const GetThemeChoice(this._repository);

  final SettingsRepository _repository;

  @override
  ResultFuture<ThemeChoice> call(NoParams params) async {
    final saved = (await _repository.getThemeChoice()).toNullable();
    return Right(saved ?? defaultThemeChoice);
  }
}
