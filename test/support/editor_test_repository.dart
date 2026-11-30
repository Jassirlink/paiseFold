import 'dart:async';

import 'package:paisafold/features/transactions/domain/ledger_entry.dart';
import 'package:paisafold/features/transactions/domain/transaction_repository.dart';

final class EditorTestRepository implements TransactionRepository {
  final drafts = <EntryDraft>[];
  Completer<void>? pendingWrite;

  @override
  Future<List<LedgerCategory>> loadCategories() async => const [
    LedgerCategory(
      id: 'food',
      kind: EntryKind.expense,
      name: 'Food',
      iconKey: 'food',
      colorKey: 'peach',
    ),
    LedgerCategory(
      id: 'salary',
      kind: EntryKind.income,
      name: 'Salary',
      iconKey: 'salary',
      colorKey: 'leaf',
    ),
  ];

  @override
  Future<void> add(EntryDraft draft) async {
    drafts.add(draft);
    await pendingWrite?.future;
  }

  @override
  Future<void> update(String id, EntryDraft draft) =>
      throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();

  @override
  Stream<List<LedgerEntry>> watchEntries(HistoryFilter filter) =>
      throw UnimplementedError();
}
