import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/ledger_database.dart';
import '../domain/ledger_entry.dart';
import '../domain/transaction_repository.dart';
import 'ledger_mapping.dart';

final class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._database);

  final LedgerDatabase _database;

  @override
  Future<List<LedgerCategory>> loadCategories() async {
    final categories = await (_database.select(
      _database.categories,
    )..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])).get();
    return List.unmodifiable(categories.map(mapCategory));
  }

  @override
  Stream<List<LedgerEntry>> watchEntries(HistoryFilter filter) => _database
      .historyRows(
        startKey: filter.month.startKey,
        endKey: filter.month.endKey,
        kind: filter.kind?.name,
        categoryId: filter.categoryId,
        search: filter.search.trim(),
      )
      .watch()
      .map(
        (rows) => List.unmodifiable(
          rows.map((row) => mapEntry(row.entry, row.category)),
        ),
      );

  @override
  Future<void> add(EntryDraft draft) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _database
        .into(_database.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            id: const Uuid().v4(),
            kind: draft.kind.name,
            categoryId: draft.categoryId,
            amountMinor: draft.amountPaise,
            dateKey: draft.date.key,
            note: Value(draft.note),
            paymentMethod: Value(draft.paymentMethod?.key),
            createdAtUtc: now,
            updatedAtUtc: now,
          ),
        );
  }

  @override
  Future<void> update(String id, EntryDraft draft) async {
    final changed =
        await (_database.update(
          _database.ledgerEntries,
        )..where((row) => row.id.equals(id))).write(
          LedgerEntriesCompanion(
            kind: Value(draft.kind.name),
            categoryId: Value(draft.categoryId),
            amountMinor: Value(draft.amountPaise),
            dateKey: Value(draft.date.key),
            note: Value(draft.note),
            paymentMethod: Value(draft.paymentMethod?.key),
            updatedAtUtc: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
          ),
        );
    if (changed == 0) throw StateError('Transaction $id no longer exists.');
  }

  @override
  Future<void> delete(String id) async {
    final changed = await (_database.delete(
      _database.ledgerEntries,
    )..where((row) => row.id.equals(id))).go();
    if (changed == 0) throw StateError('Transaction $id no longer exists.');
  }
}
