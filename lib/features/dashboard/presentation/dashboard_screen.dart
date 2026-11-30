import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/fold_theme.dart';
import '../../../core/utils/ledger_date.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/fold_widgets.dart';
import '../../transactions/domain/ledger_entry.dart';
import '../../transactions/presentation/transaction_tile.dart';
import '../domain/dashboard_repository.dart';
import 'dashboard_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onAdd,
    required this.onOpen,
    required this.onViewAll,
  });

  final VoidCallback onAdd;
  final ValueChanged<LedgerEntry> onOpen;
  final ValueChanged<LedgerMonth> onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<DashboardCubit>();
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final overview = state.overview;
        return ListView(
          key: const PageStorageKey('home'),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                const FoldMark(),
                const SizedBox(width: 11),
                Expanded(
                  child: Text('PaisaFold', style: theme.textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 24),
            MonthSwitcher(month: state.month, onChanged: cubit.selectMonth),
            const SizedBox(height: 12),
            if (overview != null)
              _SummaryCard(overview: overview)
            else if (state.failed)
              LedgerMessage(
                title: 'Summary unavailable',
                message: 'PaisaFold couldn’t read this month’s ledger.',
                actionLabel: 'Try again',
                onAction: cubit.retry,
              )
            else
              const FoldPanel(
                child: LedgerLoading(label: 'Loading monthly summary'),
              ),
            const SizedBox(height: 14),
            AddTransactionButton(onPressed: onAdd),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Recent transactions',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onViewAll(state.month),
                  child: const Text('View all'),
                ),
              ],
            ),
            if (overview?.recent.isEmpty ?? false)
              LedgerMessage(
                title: 'No transactions this month',
                message: 'Start your ledger with an income or expense.',
                artwork: const FoldMark(size: 50),
                actionLabel: 'Add your first entry',
                onAction: onAdd,
              ),
            for (final entry in overview?.recent ?? const <LedgerEntry>[])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TransactionTile(
                  key: ValueKey(entry.id),
                  entry: entry,
                  showDate: true,
                  onTap: () => onOpen(entry),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.overview});

  final MonthOverview overview;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x20173F35),
            blurRadius: 20,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: ColoredBox(
          color: FoldTheme.forest,
          child: Stack(
            children: [
              const PositionedDirectional(
                end: 0,
                top: 0,
                child: CustomPaint(size: Size(92, 76), painter: _CornerFold()),
              ),
              Padding(
                padding: const EdgeInsets.all(21),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 38),
                      child: Text(
                        'Net this month',
                        style: text.titleSmall?.copyWith(
                          color: const Color(0xFFDAE8D7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _AnimatedAmount(
                      paise: overview.netPaise,
                      style: foldWeight(text.headlineMedium!, 800).copyWith(
                        fontSize: 44,
                        height: 1.13,
                        letterSpacing: -1.8,
                        color: FoldTheme.cream,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Color(0x526C9280)),
                    const SizedBox(height: 15),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final income = _SummaryMetric(
                          label: 'Income',
                          paise: overview.incomePaise,
                          income: true,
                        );
                        final expenses = _SummaryMetric(
                          label: 'Expenses',
                          paise: overview.expensePaise,
                          income: false,
                        );
                        final textSize = MediaQuery.textScalerOf(context)
                            .scale(14);
                        return constraints.maxWidth >= 250 && textSize <= 18
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: income),
                                  const SizedBox(width: 12),
                                  Expanded(child: expenses),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  income,
                                  const SizedBox(height: 12),
                                  expenses,
                                ],
                              );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.paise,
    required this.income,
  });

  final String label;
  final int paise;
  final bool income;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: income ? const Color(0xFF365C42) : const Color(0xFF3A574D),
              shape: BoxShape.circle,
            ),
            child: Icon(
              income ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 17,
              color: income ? FoldTheme.lime : const Color(0xFFF1CAAB),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: text.bodySmall?.copyWith(color: const Color(0xFFD6E0D3)),
              ),
              const SizedBox(height: 2),
              _AnimatedAmount(
                paise: paise,
                style: text.titleSmall!.copyWith(color: FoldTheme.cream),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnimatedAmount extends StatelessWidget {
  const _AnimatedAmount({required this.paise, required this.style});

  final int paise;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final value = formatInr(paise);
    final amount = Text(
      value,
      key: ValueKey(paise),
      style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
    return Semantics(
      label: value,
      liveRegion: true,
      excludeSemantics: true,
      child: MediaQuery.disableAnimationsOf(context)
          ? amount
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [...previous, ?current],
              ),
              child: amount,
            ),
    );
  }
}

class _CornerFold extends CustomPainter {
  const _CornerFold();

  @override
  void paint(Canvas canvas, Size size) {
    final right = size.width;
    final bottom = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(9, 0)
        ..lineTo(right, 0)
        ..lineTo(right, bottom)
        ..close(),
      Paint()..color = const Color(0xFF245142),
    );
    canvas.drawPath(
      Path()
        ..moveTo(43, 0)
        ..lineTo(right, 0)
        ..lineTo(right, 49)
        ..close(),
      Paint()..color = const Color(0xFF386653),
    );
    canvas.drawPath(
      Path()
        ..moveTo(61, 0)
        ..lineTo(right, 0)
        ..lineTo(right, 31)
        ..close(),
      Paint()..color = const Color(0xFF527D61),
    );
    canvas.drawLine(
      const Offset(9, 0),
      Offset(right, bottom),
      Paint()
        ..color = const Color(0xFF40715B)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_CornerFold oldDelegate) => false;
}
