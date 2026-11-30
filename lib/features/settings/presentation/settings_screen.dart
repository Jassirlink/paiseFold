import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/fold_widgets.dart';
import '../domain/settings_repository.dart';
import 'settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.version});

  final String? version;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final cubit = context.read<SettingsCubit>();
    return ListView(
      key: const PageStorageKey('settings'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Semantics(
          header: true,
          child: Text('Settings', style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 18),
        FoldPanel(
          child: Row(
            children: [
              const FoldMark(size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PaisaFold', style: theme.textTheme.titleMedium),
                    Text(
                      version == null
                          ? 'Version unavailable'
                          : 'Version $version',
                      style: muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Semantics(
          header: true,
          child: Text('Appearance', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) {
            if (state.phase == SettingsPhase.loading) {
              return const LedgerLoading(label: 'Loading appearance');
            }
            if (state.phase == SettingsPhase.loadFailed) {
              return LedgerMessage(
                title: 'Appearance unavailable',
                message: 'PaisaFold couldn’t load your theme preference.',
                actionLabel: 'Try again',
                onAction: cubit.load,
              );
            }
            return FoldPanel(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RadioGroup<ThemePreference>(
                    groupValue: state.theme,
                    onChanged: (value) {
                      if (value != null) cubit.setTheme(value);
                    },
                    child: Column(
                      children: [
                        for (final (preference, label, icon) in const [
                          (
                            ThemePreference.system,
                            'System',
                            Icons.settings_suggest_outlined,
                          ),
                          (
                            ThemePreference.light,
                            'Light',
                            Icons.light_mode_outlined,
                          ),
                          (
                            ThemePreference.dark,
                            'Dark',
                            Icons.dark_mode_outlined,
                          ),
                        ])
                          RadioListTile<ThemePreference>(
                            enabled: state.phase != SettingsPhase.saving,
                            title: Text(label),
                            value: preference,
                            selected: state.theme == preference,
                            secondary: Icon(icon),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (state.saveFailed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          'Couldn’t save the theme. Choose it again to retry.',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 22),
        Semantics(
          header: true,
          child: Text('Ledger', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        FoldPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Currency', style: theme.textTheme.titleSmall),
              const SizedBox(height: 3),
              Text('Indian rupee (INR · ₹)', style: muted),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              Text('On-device storage', style: theme.textTheme.titleSmall),
              const SizedBox(height: 3),
              Text(
                'Your entries and preferences are stored on this device. Clearing app data or uninstalling PaisaFold removes the ledger.',
                style: muted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
