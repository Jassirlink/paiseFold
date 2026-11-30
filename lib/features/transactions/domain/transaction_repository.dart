import '../../../core/utils/ledger_date.dart';
import 'ledger_entry.dart';

typedef HistoryFilter = ({
  LedgerMonth month,
  EntryKind? kind,
  String? categoryId,
  String search,
});

abstract interface class TransactionRepository {
  Future<List<LedgerCategory>> loadCategories();
  Stream<List<LedgerEntry>> watchEntries(HistoryFilter filter);

  Future<void> add(EntryDraft draft);
  Future<void> update(String id, EntryDraft draft);
  Future<void> delete(String id);
}
