import '../../../core/database/ledger_database.dart';
import '../../../core/utils/ledger_date.dart';
import '../../transactions/data/ledger_mapping.dart';
import '../domain/dashboard_repository.dart';

final class DriftDashboardRepository implements DashboardRepository {
  DriftDashboardRepository(this._database);

  final LedgerDatabase _database;

  @override
  Stream<MonthOverview> watchMonth(LedgerMonth month) => _database
      .monthRows(startKey: month.startKey, endKey: month.endKey)
      .watch()
      .map((rows) {
        final totals = rows.first;
        return MonthOverview(
          incomePaise: totals.incomeMinor,
          expensePaise: totals.expenseMinor,
          recent: List.unmodifiable([
            for (final row in rows)
              if (row.entry != null) mapEntry(row.entry!, row.category!),
          ]),
        );
      });
}
