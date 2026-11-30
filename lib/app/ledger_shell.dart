import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../core/utils/ledger_date.dart';
import '../features/dashboard/presentation/dashboard_cubit.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/transactions/domain/ledger_entry.dart';
import '../features/transactions/presentation/entry_editor_cubit.dart';
import '../features/transactions/presentation/entry_editor_screen.dart';
import '../features/transactions/presentation/history_cubit.dart';
import '../features/transactions/presentation/history_screen.dart';

enum _Destination { home, transactions, settings }

class LedgerShell extends StatefulWidget {
  const LedgerShell({super.key, required this.services, required this.version});

  final GetIt services;
  final String? version;

  @override
  State<LedgerShell> createState() => _LedgerShellState();
}

class _LedgerShellState extends State<LedgerShell> {
  var _destination = _Destination.home;

  void _select(_Destination destination) {
    if (_destination == destination) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _destination = destination);
  }

  void _showHistory(LedgerMonth month) {
    context.read<HistoryCubit>().showMonth(month);
    _select(_Destination.transactions);
  }

  Future<void> _openEditor([LedgerEntry? entry]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final result = await Navigator.of(context).push<EditorResult>(
      PageRouteBuilder(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 210),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 170),
        pageBuilder: (context, animation, secondaryAnimation) => BlocProvider(
          create: (_) => widget.services<EntryEditorCubit>(),
          child: EntryEditorScreen(existing: entry),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
              child: child,
            ),
      ),
    );
    if (!mounted || result == null) return;
    if (result.change == EntryChange.added) {
      if (_destination == _Destination.home) {
        context.read<DashboardCubit>().selectMonth(result.date.ledgerMonth);
      } else if (_destination == _Destination.transactions) {
        context.read<HistoryCubit>().selectMonth(result.date.ledgerMonth);
      }
    }
    final message = switch (result.change) {
      EntryChange.added => 'Transaction added',
      EntryChange.edited => 'Transaction updated',
      EntryChange.deleted => 'Transaction deleted',
    };
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        onAdd: _openEditor,
        onOpen: _openEditor,
        onViewAll: _showHistory,
      ),
      HistoryScreen(onAdd: _openEditor, onOpen: _openEditor),
      SettingsScreen(version: widget.version),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: IndexedStack(
              index: _destination.index,
              children: [
                for (var i = 0; i < pages.length; i++)
                  ExcludeFocus(
                    excluding: i != _destination.index,
                    child: TickerMode(
                      enabled: i == _destination.index,
                      child: pages[i],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _LedgerNavBar(
        selected: _destination,
        onSelect: _select,
      ),
    );
  }
}

class _LedgerNavBar extends StatelessWidget {
  const _LedgerNavBar({required this.selected, required this.onSelect});

  final _Destination selected;
  final ValueChanged<_Destination> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: colors.surfaceContainerLow,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Row(
                children: [
                  for (final (destination, label, icon, activeIcon) in const [
                    (
                      _Destination.home,
                      'Home',
                      Icons.home_outlined,
                      Icons.home_rounded,
                    ),
                    (
                      _Destination.transactions,
                      'Transactions',
                      Icons.receipt_long_outlined,
                      Icons.receipt_long_rounded,
                    ),
                    (
                      _Destination.settings,
                      'Settings',
                      Icons.settings_outlined,
                      Icons.settings_rounded,
                    ),
                  ])
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: selected == destination,
                        label: label,
                        onTap: () => onSelect(destination),
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: () => onSelect(destination),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(3, 8, 3, 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedContainer(
                                  duration: reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 150),
                                  width: 54,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: selected == destination
                                        ? colors.primaryContainer
                                        : Colors.transparent,
                                  ),
                                  child: Icon(
                                    selected == destination ? activeIcon : icon,
                                    size: 21,
                                    color: selected == destination
                                        ? colors.onPrimaryContainer
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: selected == destination
                                        ? colors.onSurface
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
