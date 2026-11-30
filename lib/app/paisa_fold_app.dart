import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../core/theme/fold_theme.dart';
import '../features/dashboard/presentation/dashboard_cubit.dart';
import '../features/settings/domain/settings_repository.dart';
import '../features/settings/presentation/settings_cubit.dart';
import '../features/transactions/presentation/history_cubit.dart';
import 'ledger_shell.dart';

class PaisaFoldApp extends StatelessWidget {
  const PaisaFoldApp({super.key, required this.services, this.version});

  final GetIt services;
  final String? version;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => services<SettingsCubit>()),
      BlocProvider(create: (_) => services<DashboardCubit>()),
      BlocProvider(create: (_) => services<HistoryCubit>()),
    ],
    child: BlocSelector<SettingsCubit, SettingsState, ThemePreference>(
      selector: (state) => state.theme,
      builder: (context, theme) => MaterialApp(
        title: 'PaisaFold',
        debugShowCheckedModeBanner: false,
        theme: FoldTheme.light,
        darkTheme: FoldTheme.dark,
        themeAnimationDuration: Duration.zero,
        themeMode: switch (theme) {
          ThemePreference.system => ThemeMode.system,
          ThemePreference.light => ThemeMode.light,
          ThemePreference.dark => ThemeMode.dark,
        },
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              statusBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
            ),
            child: child!,
          );
        },
        home: LedgerShell(services: services, version: version),
      ),
    ),
  );
}
