import 'dart:async';

import 'package:bitcoin_ticker/core/logging/app_logger.dart';
import 'package:bitcoin_ticker/core/utils/theme_choice.dart';
import 'package:bitcoin_ticker/features/settings/domain/usecases/save_theme_choice.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The theme the user picked (F14). It lies above `MaterialApp`, so it starts
/// with the saved choice: the first frame must already have its colours.
class ThemeCubit extends Cubit<ThemeChoice> {
  ThemeCubit(
    super.initialState, {
    required SaveThemeChoice saveThemeChoice,
    required AppLogger logger,
  }) : _saveThemeChoice = saveThemeChoice,
       _logger = logger;

  final SaveThemeChoice _saveThemeChoice;
  final AppLogger _logger;

  void select(ThemeChoice choice) {
    if (choice == state) return;
    emit(choice);
    // A failed save keeps the theme: the store has logged it.
    unawaited(_saveThemeChoice(choice));
  }

  @override
  void onChange(Change<ThemeChoice> change) {
    super.onChange(change);
    _logger.log(
      LogLevel.info,
      'State changed to ${change.nextState.runtimeType}',
      forCaller: true,
    );
  }
}
