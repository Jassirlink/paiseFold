import '../../../core/database/ledger_database.dart';
import '../domain/settings_repository.dart';

final class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._database);

  final LedgerDatabase _database;

  @override
  Future<ThemePreference> loadTheme() async {
    final preference = await _database
        .select(_database.appPreferences)
        .getSingleOrNull();
    return preference == null
        ? ThemePreference.system
        : ThemePreference.values.byName(preference.theme);
  }

  @override
  Future<void> saveTheme(ThemePreference theme) => _database
      .into(_database.appPreferences)
      .insertOnConflictUpdate(PreferenceRow(id: 1, theme: theme.name));
}
