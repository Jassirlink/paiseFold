import 'package:flutter/material.dart';

import '../../../core/utils/money.dart';
import '../../../core/widgets/fold_widgets.dart';
import '../domain/ledger_entry.dart';

class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = 44});

  final LedgerCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = switch (category.iconKey) {
      'food' => Icons.restaurant_rounded,
      'groceries' => Icons.shopping_basket_outlined,
      'transport' => Icons.directions_bus_outlined,
      'shopping' => Icons.shopping_bag_outlined,
      'bills' => Icons.receipt_long_outlined,
      'health' => Icons.favorite_border_rounded,
      'entertainment' => Icons.movie_outlined,
      'salary' => Icons.account_balance_wallet_outlined,
      'freelance' => Icons.laptop_mac_rounded,
      'gifts' => Icons.card_giftcard_rounded,
      'other-income' => Icons.south_west_rounded,
      _ => Icons.more_horiz_rounded,
    };
    final (background, foreground) = switch (category.colorKey) {
      'peach' => (const Color(0xFFF7E2CF), const Color(0xFF814727)),
      'leaf' => (const Color(0xFFE3EDCC), const Color(0xFF46602E)),
      'blue' => (const Color(0xFFE0EBF2), const Color(0xFF325B73)),
      'lilac' => (const Color(0xFFEBE2F3), const Color(0xFF65457C)),
      'sand' => (const Color(0xFFF2E7C8), const Color(0xFF715326)),
      'rose' => (const Color(0xFFF5E0E1), const Color(0xFF81454D)),
      _ => (const Color(0xFFE7EAE2), const Color(0xFF3D5C4A)),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Icon(icon, color: foreground, size: size * 0.51),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.showDate = false,
  });

  final LedgerEntry entry;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final income = entry.kind == EntryKind.income;
    final note = entry.note;
    final payment = entry.paymentMethod?.label;
    final date = dateLabel(entry.date);
    final detail = [?note, if (showDate) date else ?payment].join(' · ');
    final amount = formatInr(
      income ? entry.amountPaise : -entry.amountPaise,
      showPlus: income,
    );
    final amountWidget = Text(
      amount,
      style: theme.textTheme.titleSmall?.copyWith(
        color: income ? colors.primary : colors.onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: BorderSide(color: colors.outlineVariant),
    );
    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      label:
          '${entry.category.name}, ${income ? 'income' : 'expense'}, ${formatInr(entry.amountPaise)}, $date'
          '${note == null ? '' : ', $note'}${payment == null ? '' : ', $payment'}',
      child: Material(
        color: colors.surfaceContainerLow,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final roomy =
                    constraints.maxWidth >= 270 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 20;
                return Row(
                  children: [
                    CategoryIcon(entry.category),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.category.name,
                            style: theme.textTheme.titleSmall,
                          ),
                          if (detail.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (!roomy) ...[
                            const SizedBox(height: 4),
                            amountWidget,
                          ],
                        ],
                      ),
                    ),
                    if (roomy) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 0,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * 0.55,
                          ),
                          child: amountWidget,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
