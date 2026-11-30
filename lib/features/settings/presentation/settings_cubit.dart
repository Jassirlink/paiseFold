import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/settings_repository.dart';

enum SettingsPhase { loading, loadFailed, ready, saving }

typedef SettingsState = ({
  ThemePreference theme,
  SettingsPhase phase,
  bool saveFailed,
});

final class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repository)
    : super((
        theme: ThemePreference.system,
        phase: SettingsPhase.loading,
        saveFailed: false,
      )) {
    unawaited(load());
  }

  final SettingsRepository _repository;

  Future<void> load() async {
    emit((theme: state.theme, phase: SettingsPhase.loading, saveFailed: false));
    try {
      final theme = await _repository.loadTheme();
      if (!isClosed) {
        emit((theme: theme, phase: SettingsPhase.ready, saveFailed: false));
      }
    } catch (_) {
      if (!isClosed) {
        emit((
          theme: state.theme,
          phase: SettingsPhase.loadFailed,
          saveFailed: false,
        ));
      }
    }
  }

  Future<void> setTheme(ThemePreference theme) async {
    if (state.phase != SettingsPhase.ready || state.theme == theme) return;
    final previous = state.theme;
    emit((theme: previous, phase: SettingsPhase.saving, saveFailed: false));
    try {
      await _repository.saveTheme(theme);
      if (!isClosed) {
        emit((theme: theme, phase: SettingsPhase.ready, saveFailed: false));
      }
    } catch (_) {
      if (!isClosed) {
        emit((theme: previous, phase: SettingsPhase.ready, saveFailed: true));
      }
    }
  }
}
