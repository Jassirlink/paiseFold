import 'package:drift/drift.dart';

part 'ledger_database.g.dart';

@DriftDatabase(include: {'ledger.drift'})
class LedgerDatabase extends _$LedgerDatabase {
  LedgerDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      await batch((batch) {
        batch.insertAll(
          categories,
          _defaultCategories,
          mode: InsertMode.insertOrIgnore,
        );
      });
    }),
    onUpgrade: (migrator, from, to) async {
      throw UnsupportedError(
        'Missing PaisaFold database migration $from → $to.',
      );
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

const _defaultCategories = [
  CategoryRow(
    id: 'food',
    kind: 'expense',
    name: 'Food',
    iconKey: 'food',
    colorKey: 'peach',
    sortOrder: 0,
  ),
  CategoryRow(
    id: 'groceries',
    kind: 'expense',
    name: 'Groceries',
    iconKey: 'groceries',
    colorKey: 'leaf',
    sortOrder: 1,
  ),
  CategoryRow(
    id: 'transport',
    kind: 'expense',
    name: 'Transport',
    iconKey: 'transport',
    colorKey: 'blue',
    sortOrder: 2,
  ),
  CategoryRow(
    id: 'shopping',
    kind: 'expense',
    name: 'Shopping',
    iconKey: 'shopping',
    colorKey: 'lilac',
    sortOrder: 3,
  ),
  CategoryRow(
    id: 'bills',
    kind: 'expense',
    name: 'Bills',
    iconKey: 'bills',
    colorKey: 'sand',
    sortOrder: 4,
  ),
  CategoryRow(
    id: 'health',
    kind: 'expense',
    name: 'Health',
    iconKey: 'health',
    colorKey: 'rose',
    sortOrder: 5,
  ),
  CategoryRow(
    id: 'entertainment',
    kind: 'expense',
    name: 'Entertainment',
    iconKey: 'entertainment',
    colorKey: 'lilac',
    sortOrder: 6,
  ),
  CategoryRow(
    id: 'other-expense',
    kind: 'expense',
    name: 'Other',
    iconKey: 'other',
    colorKey: 'stone',
    sortOrder: 7,
  ),
  CategoryRow(
    id: 'salary',
    kind: 'income',
    name: 'Salary',
    iconKey: 'salary',
    colorKey: 'leaf',
    sortOrder: 8,
  ),
  CategoryRow(
    id: 'freelance',
    kind: 'income',
    name: 'Freelance',
    iconKey: 'freelance',
    colorKey: 'blue',
    sortOrder: 9,
  ),
  CategoryRow(
    id: 'gifts',
    kind: 'income',
    name: 'Gifts',
    iconKey: 'gifts',
    colorKey: 'rose',
    sortOrder: 10,
  ),
  CategoryRow(
    id: 'other-income',
    kind: 'income',
    name: 'Other income',
    iconKey: 'other-income',
    colorKey: 'sand',
    sortOrder: 11,
  ),
];
