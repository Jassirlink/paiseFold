import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/fold_widgets.dart';
import '../domain/ledger_entry.dart';
import 'history_cubit.dart';
import 'transaction_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.onAdd, required this.onOpen});

  final VoidCallback onAdd;
  final ValueChanged<LedgerEntry> onOpen;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<HistoryCubit>();
    return BlocConsumer<HistoryCubit, HistoryState>(
      listenWhen: (before, after) =>
          before.filter.search != after.filter.search,
      listener: (context, state) {
        final search = state.filter.search;
        if (_search.text != search) _search.text = search;
      },
      builder: (context, state) {
        final filter = state.filter;
        final entries = state.results.entries;
        final categories = state.catalog.categories;
        final narrowed =
            filter.kind != null ||
            filter.categoryId != null ||
            filter.search.trim().isNotEmpty;
        final categoryName = categories
            ?.where((category) => category.id == filter.categoryId)
            .firstOrNull
            ?.name;
        return CustomScrollView(
          key: const PageStorageKey('history'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Transactions',
                              style: theme.textTheme.headlineMedium,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AddTransactionButton(
                          onPressed: widget.onAdd,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    MonthSwitcher(
                      month: filter.month,
                      onChanged: cubit.selectMonth,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      onChanged: cubit.search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Search notes or categories',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: filter.search.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () => cubit.search(''),
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterMenu(
                          tooltip: 'Filter by type',
                          label: switch (filter.kind) {
                            EntryKind.expense => 'Expenses',
                            EntryKind.income => 'Income',
                            null => 'All types',
                          },
                          selected: filter.kind?.name ?? '',
                          options: const [
                            ('', 'All types'),
                            ('expense', 'Expenses'),
                            ('income', 'Income'),
                          ],
                          onSelected: (value) => cubit.selectKind(
                            value.isEmpty
                                ? null
                                : EntryKind.values.byName(value),
                          ),
                        ),
                        _FilterMenu(
                          tooltip: 'Filter by category',
                          label: categoryName ?? 'All categories',
                          selected: filter.categoryId ?? '',
                          enabled: categories != null,
                          options: [
                            const ('', 'All categories'),
                            for (final category
                                in categories ?? const <LedgerCategory>[])
                              if (filter.kind == null ||
                                  category.kind == filter.kind)
                                (category.id, category.name),
                          ],
                          onSelected: (value) => cubit.selectCategory(
                            value.isEmpty ? null : value,
                          ),
                        ),
                      ],
                    ),
                    if (state.catalog.failed && !state.results.failed)
                      TextButton(
                        onPressed: cubit.loadCategories,
                        child: const Text('Reload categories'),
                      ),
                  ],
                ),
              ),
            ),
            if (entries != null && entries.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                sliver: SliverList.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final startsDay =
                        index == 0 || entry.date != entries[index - 1].date;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (startsDay)
                            Padding(
                              padding: EdgeInsets.only(
                                top: index == 0 ? 0 : 10,
                                bottom: 8,
                              ),
                              child: Semantics(
                                header: true,
                                child: Text(
                                  dayHeading(entry.date),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          TransactionTile(
                            key: ValueKey(entry.id),
                            entry: entry,
                            onTap: () => widget.onOpen(entry),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                sliver: SliverToBoxAdapter(
                  child: state.results.failed
                      ? LedgerMessage(
                          title: 'History unavailable',
                          message: 'PaisaFold couldn’t read your transactions.',
                          actionLabel: 'Try again',
                          onAction: cubit.retry,
                        )
                      : entries == null
                      ? const LedgerLoading(label: 'Loading transactions')
                      : LedgerMessage(
                          title: narrowed
                              ? 'No matching transactions'
                              : 'No transactions this month',
                          message: narrowed
                              ? 'Try a different search or clear your filters.'
                              : 'Income and expenses for this month will appear here.',
                          actionLabel: narrowed
                              ? 'Clear filters'
                              : 'Add a transaction',
                          onAction: narrowed
                              ? () => cubit.showMonth(filter.month)
                              : widget.onAdd,
                        ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({
    required this.tooltip,
    required this.label,
    required this.selected,
    required this.options,
    required this.onSelected,
    this.enabled = true,
  });

  final String tooltip;
  final String label;
  final String selected;
  final List<(String, String)> options;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filtered = selected.isNotEmpty;
    return PopupMenuButton<String>(
      tooltip: tooltip,
      enabled: enabled,
      initialValue: selected,
      onSelected: onSelected,
      borderRadius: BorderRadius.circular(14),
      itemBuilder: (context) => [
        for (final (value, name) in options)
          CheckedPopupMenuItem(
            value: value,
            checked: value == selected,
            child: Text(name),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: filtered
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: enabled ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 5),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 19),
          ],
        ),
      ),
    );
  }
}
