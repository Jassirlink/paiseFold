import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/fold_theme.dart';
import '../utils/ledger_date.dart';

String monthLabel(LedgerMonth month) =>
    DateFormat('MMMM yyyy').format(month.firstDay.toCalendarDate());
String dateLabel(LedgerDate date) =>
    DateFormat('d MMMM yyyy').format(date.toCalendarDate());
String dayHeading(LedgerDate date) =>
    DateFormat('EEEE, d MMMM').format(date.toCalendarDate());

class FoldMark extends StatelessWidget {
  const FoldMark({super.key, this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: FoldTheme.forest,
      borderRadius: BorderRadius.circular(size * 0.29),
    ),
    child: SizedBox.square(
      dimension: size,
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset('assets/brand/fold.png', excludeFromSemantics: true),
      ),
    ),
  );
}

class FoldPanel extends StatelessWidget {
  const FoldPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
  });

  final LedgerMonth month;
  final ValueChanged<LedgerMonth> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              monthLabel(month),
              style: theme.textTheme.headlineSmall,
            ),
          ),
        ),
        const SizedBox(width: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: month.hasPrevious
                    ? () => onChanged(month.shift(-1))
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: month.hasNext
                    ? () => onChanged(month.shift(1))
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class LedgerMessage extends StatelessWidget {
  const LedgerMessage({
    super.key,
    required this.title,
    required this.message,
    this.artwork,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final Widget? artwork;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FoldPanel(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            if (artwork != null) ...[artwork!, const SizedBox(height: 8)],
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (onAction != null) ...[
              const SizedBox(height: 4),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class AddTransactionButton extends StatelessWidget {
  const AddTransactionButton({super.key, this.onPressed, this.compact = false});

  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: FoldTheme.lime,
      foregroundColor: FoldTheme.forest,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 20,
        vertical: 14,
      ),
    ),
    icon: const Icon(Icons.add_rounded),
    label: Text(
      compact ? 'Add' : 'Add transaction',
      textAlign: TextAlign.center,
    ),
  );
}

class LedgerLoading extends StatelessWidget {
  const LedgerLoading({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: MediaQuery.disableAnimationsOf(context)
          ? Semantics(
              liveRegion: true,
              child: Text(label, textAlign: TextAlign.center),
            )
          : CircularProgressIndicator(semanticsLabel: label),
    ),
  );
}
