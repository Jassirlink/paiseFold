import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisafold/core/database/ledger_database.dart';
import 'package:paisafold/core/utils/ledger_date.dart';
import 'package:paisafold/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:paisafold/features/dashboard/domain/dashboard_repository.dart';
import 'package:paisafold/features/settings/data/drift_settings_repository.dart';
import 'package:paisafold/features/settings/domain/settings_repository.dart';
import 'package:paisafold/features/transactions/data/drift_transaction_repository.dart';
import 'package:paisafold/features/transactions/domain/ledger_entry.dart';
import 'package:paisafold/features/transactions/domain/transaction_repository.dart';

final _february = LedgerMonth(2024, 2);

HistoryFilter _filter(
  LedgerMonth month, {
  EntryKind? kind,
  String? categoryId,
  String search = '',
}) => (month: month, kind: kind, categoryId: categoryId, search: search);

EntryDraft _draft(
  LedgerDate date, {
  EntryKind kind = EntryKind.expense,
  int paise = 12550,
  String? note,
  PaymentMethod? paymentMethod,
}) => EntryDraft(
  kind: kind,
  amountPaise: paise,
  categoryId: kind == EntryKind.expense ? 'food' : 'salary',
  date: date,
  note: note,
  paymentMethod: paymentMethod,
);

Future<MonthOverview> _next(StreamIterator<MonthOverview> iterator) async {
  expect(await iterator.moveNext().timeout(const Duration(seconds: 5)), isTrue);
  return iterator.current;
}

void main() {
  test('keeps monthly totals and recent rows reactive through CRUD', () async {
    final db = LedgerDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final transactions = DriftTransactionRepository(db);
    final dashboard = DriftDashboardRepository(db);
    final summary = StreamIterator(dashboard.watchMonth(_february));
    addTearDown(summary.cancel);

    final empty = await _next(summary);
    expect((empty.incomePaise, empty.expensePaise, empty.netPaise), (0, 0, 0));
    expect(empty.recent, isEmpty);

    await transactions.add(
      _draft(LedgerDate(2024, 2, 1), kind: EntryKind.income, paise: 100001),
    );
    final income = await _next(summary);
    expect(
      (income.incomePaise, income.expensePaise, income.netPaise),
      (100001, 0, 100001),
    );
    expect(income.recent.single.category.id, 'salary');

    await transactions.add(
      _draft(
        LedgerDate(2024, 2, 29),
        note: '  Dinner  ',
        paymentMethod: PaymentMethod.upi,
      ),
    );
    final both = await _next(summary);
    expect(
      (both.incomePaise, both.expensePaise, both.netPaise),
      (100001, 12550, 87451),
    );
    final expense = both.recent.first;
    expect(expense.note, 'Dinner');
    expect(expense.paymentMethod, PaymentMethod.upi);
    expect(expense.createdAtUtc.isUtc && expense.updatedAtUtc.isUtc, isTrue);

    await transactions.update(
      expense.id,
      _draft(LedgerDate(2024, 2, 10), paise: 120003),
    );
    final changed = await _next(summary);
    expect(
      (changed.incomePaise, changed.expensePaise, changed.netPaise),
      (100001, 120003, -20002),
    );
    expect(changed.recent.first.id, expense.id);
    expect(changed.recent.first.createdAtUtc, expense.createdAtUtc);
    expect(changed.recent.first.date, LedgerDate(2024, 2, 10));
    expect(changed.recent.first.paymentMethod, isNull);
    expect(changed.recent.first.note, isNull);

    await transactions.delete(expense.id);
    final deleted = await _next(summary);
    expect((deleted.expensePaise, deleted.netPaise), (0, 100001));
    expect(deleted.recent.single.id, income.recent.single.id);
  });

  test('selects leap-month boundaries and combines history filters and literal search', () async {
    final db = LedgerDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final transactions = DriftTransactionRepository(db);
    final dashboard = DriftDashboardRepository(db);
    await transactions.add(_draft(LedgerDate(2024, 1, 31)));
    await transactions.add(
      _draft(LedgerDate(2024, 2, 1), kind: EntryKind.income, paise: 25001),
    );
    await transactions.add(
      _draft(LedgerDate(2024, 2, 29), paise: 10550, note: 'LUNCH 10% off'),
    );
    await transactions.add(_draft(LedgerDate(2024, 3, 1)));
    for (var day = 2; day <= 6; day++) {
      await transactions.add(_draft(LedgerDate(2024, 2, day), paise: 1));
    }

    final overview = await dashboard.watchMonth(_february).first;
    expect(
      (overview.incomePaise, overview.expensePaise, overview.netPaise),
      (25001, 10555, 14446),
    );
    expect(overview.recent, hasLength(5));
    expect(overview.recent.first.date, LedgerDate(2024, 2, 29));
    expect(
      await transactions.watchEntries(_filter(_february)).first,
      hasLength(7),
    );
    expect(
      await transactions
          .watchEntries(_filter(_february, search: ' fooD '))
          .first,
      hasLength(6),
    );
    expect(
      (await transactions
              .watchEntries(_filter(_february, search: 'lunch 10%'))
              .first)
          .single
          .amountPaise,
      10550,
    );
    expect(
      await transactions
          .watchEntries(_filter(_february, search: '% off'))
          .first,
      hasLength(1),
    );
    final income = await transactions
        .watchEntries(
          _filter(_february, kind: EntryKind.income, categoryId: 'salary'),
        )
        .first;
    expect(income.single.date, LedgerDate(2024, 2, 1));
    expect(
      await transactions.watchEntries(_filter(LedgerMonth(2024, 3))).first,
      hasLength(1),
    );
  });

  test(
    'enforces positive amounts, valid dates and matching categories in SQLite',
    () async {
      final db = LedgerDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      Future<void> insert({
        int paise = 100,
        int date = 20240229,
        String category = 'food',
      }) => db.customStatement(
        'INSERT INTO ledger_entries (id, kind, category_id, amount_minor, date_key, created_at_utc, updated_at_utc) '
        "VALUES ('check', 'expense', ?, ?, ?, 1, 1)",
        [category, paise, date],
      );

      await expectLater(
        insert(paise: 0),
        throwsA(
          predicate<Object>((error) => '$error'.contains('CHECK constraint')),
        ),
      );
      await expectLater(
        insert(date: 20230229),
        throwsA(
          predicate<Object>((error) => '$error'.contains('CHECK constraint')),
        ),
      );
      await expectLater(
        insert(category: 'salary'),
        throwsA(
          predicate<Object>(
            (error) => '$error'.contains('FOREIGN KEY constraint'),
          ),
        ),
      );
      await insert();
      expect(await db.select(db.ledgerEntries).get(), hasLength(1));
    },
  );

  test(
    'reopens the same file with entries, stable categories and theme intact',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'paisafold_test_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File.fromUri(directory.uri.resolve('ledger.sqlite'));
      final first = LedgerDatabase(NativeDatabase(file));
      late final String id;
      try {
        final transactions = DriftTransactionRepository(first);
        final categories = await transactions.loadCategories();
        expect(categories.map((category) => category.id), [
          'food',
          'groceries',
          'transport',
          'shopping',
          'bills',
          'health',
          'entertainment',
          'other-expense',
          'salary',
          'freelance',
          'gifts',
          'other-income',
        ]);
        expect(
          await transactions.watchEntries(_filter(_february)).first,
          isEmpty,
        );
        await transactions.add(
          _draft(LedgerDate(2024, 2, 29), paymentMethod: PaymentMethod.card),
        );
        id = (await transactions.watchEntries(_filter(_february)).first)
            .single
            .id;
        final settings = DriftSettingsRepository(first);
        expect(await settings.loadTheme(), ThemePreference.system);
        await settings.saveTheme(ThemePreference.dark);
      } finally {
        await first.close();
      }

      final reopened = LedgerDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final transactions = DriftTransactionRepository(reopened);
      expect(await transactions.loadCategories(), hasLength(12));
      final saved =
          (await transactions.watchEntries(_filter(_february)).first).single;
      expect(
        (saved.id, saved.date.key, saved.amountPaise, saved.paymentMethod),
        (id, 20240229, 12550, PaymentMethod.card),
      );
      expect(
        await DriftSettingsRepository(reopened).loadTheme(),
        ThemePreference.dark,
      );
      expect(
        (await reopened.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        1,
      );
    },
  );
}
