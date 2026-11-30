import 'package:drift_flutter/drift_flutter.dart';
import 'package:get_it/get_it.dart';

import '../../features/dashboard/data/drift_dashboard_repository.dart';
import '../../features/dashboard/domain/dashboard_repository.dart';
import '../../features/dashboard/presentation/dashboard_cubit.dart';
import '../../features/settings/data/drift_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/settings/presentation/settings_cubit.dart';
import '../../features/transactions/data/drift_transaction_repository.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../../features/transactions/presentation/entry_editor_cubit.dart';
import '../../features/transactions/presentation/history_cubit.dart';
import '../database/ledger_database.dart';
import '../utils/ledger_date.dart';

GetIt configureDependencies({LedgerDatabase? database}) {
  final services = GetIt.asNewInstance();
  services.registerSingleton<LedgerDatabase>(
    database ?? LedgerDatabase(driftDatabase(name: 'paisafold')),
    dispose: (database) => database.close(),
  );
  services.registerLazySingleton<TransactionRepository>(
    () => DriftTransactionRepository(services()),
  );
  services.registerLazySingleton<DashboardRepository>(
    () => DriftDashboardRepository(services()),
  );
  services.registerLazySingleton<SettingsRepository>(
    () => DriftSettingsRepository(services()),
  );
  services.registerFactory(
    () => DashboardCubit(services(), LedgerMonth.current()),
  );
  services.registerFactory(
    () => HistoryCubit(services(), LedgerMonth.current()),
  );
  services.registerFactory(() => EntryEditorCubit(services()));
  services.registerFactory(() => SettingsCubit(services()));
  return services;
}
