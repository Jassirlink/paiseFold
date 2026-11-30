import '../../../core/utils/ledger_date.dart';
import '../../transactions/domain/ledger_entry.dart';

final class MonthOverview {
  const MonthOverview({
    required this.incomePaise,
    required this.expensePaise,
    required this.recent,
  });

  final int incomePaise;
  final int expensePaise;
  final List<LedgerEntry> recent;

  int get netPaise => incomePaise - expensePaise;
}

abstract interface class DashboardRepository {
  Stream<MonthOverview> watchMonth(LedgerMonth month);
}
