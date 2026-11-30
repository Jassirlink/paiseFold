import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisafold/core/database/ledger_database.dart';
import 'package:paisafold/core/utils/ledger_date.dart';
import 'package:paisafold/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:paisafold/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:paisafold/features/settings/data/drift_settings_repository.dart';
import 'package:paisafold/features/settings/domain/settings_repository.dart';
import 'package:paisafold/features/settings/presentation/settings_cubit.dart';
import 'package:paisafold/features/transactions/data/drift_transaction_repository.dart';
import 'package:paisafold/features/transactions/domain/ledger_entry.dart';
import 'package:paisafold/features/transactions/presentation/entry_editor_cubit.dart';
import 'package:paisafold/features/transactions/presentation/history_cubit.dart';

import '../support/editor_test_repository.dart';

Future<T> _waitFor<T>(Cubit<T> cubit, bool Function(T) matches) =>
    matches(cubit.state)
    ? Future.value(cubit.state)
    : cubit.stream.firstWhere(matches).timeout(const Duration(seconds: 5));

void main() {
  test(
    'dashboard and history follow committed writes and month changes',
    () async {
      final db = LedgerDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftTransactionRepository(db);
      final month = LedgerMonth(2026, 11);
      final dashboard = DashboardCubit(DriftDashboardRepository(db), month);
      final history = HistoryCubit(repo, month);
      addTearDown(dashboard.close);
      addTearDown(history.close);

      await _waitFor(dashboard, (state) => state.overview != null);
      await _waitFor(
        history,
        (state) =>
            state.results.entries != null && state.catalog.categories != null,
      );
      await repo.add(
        EntryDraft(
          kind: EntryKind.expense,
          amountPaise: 3510,
          categoryId: 'food',
          date: month.firstDay,
          note: 'Lunch',
        ),
      );
      final home = await _waitFor(
        dashboard,
        (state) => state.overview?.expensePaise == 3510,
      );
      expect(home.overview!.netPaise, -3510);
      final list = await _waitFor(
        history,
        (state) => state.results.entries?.length == 1,
      );
      expect(list.results.entries!.single.note, 'Lunch');

      history.selectCategory('food');
      history.selectKind(EntryKind.income);
      expect(history.state.filter.categoryId, isNull);
      expect(
        (await _waitFor(
          history,
          (state) => state.results.entries != null,
        )).results.entries,
        isEmpty,
      );
      history.showMonth(month);
      history.search('LUNCH');
      expect(
        (await _waitFor(
          history,
          (state) => state.results.entries != null,
        )).results.entries,
        hasLength(1),
      );

      final earlier = month.shift(-1);
      dashboard.selectMonth(earlier);
      final switched = await _waitFor(
        dashboard,
        (state) => state.month == earlier && state.overview != null,
      );
      expect(switched.overview!.recent, isEmpty);
    },
  );

  test(
    'editor blocks overlapping submissions through a committed write',
    () async {
      final repo = EditorTestRepository()..pendingWrite = Completer<void>();
      final editor = EntryEditorCubit(repo);
      addTearDown(editor.close);
      await _waitFor(editor, (state) => state.phase == EditorPhase.ready);
      final draft = EntryDraft(
        kind: EntryKind.expense,
        amountPaise: 1400,
        categoryId: 'food',
        date: LedgerDate(2026, 11, 27),
      );

      final first = editor.save(draft);
      expect(editor.state.phase, EditorPhase.saving);
      expect(await editor.save(draft), isFalse);
      expect(repo.drafts, [draft]);
      repo.pendingWrite!.complete();
      expect(await first, isTrue);
      expect(editor.state.phase, EditorPhase.finished);
      expect(await editor.save(draft), isFalse);
    },
  );

  test('settings emits the persisted appearance and reloads it', () async {
    final db = LedgerDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DriftSettingsRepository(db);
    final settings = SettingsCubit(repo);
    addTearDown(settings.close);
    expect(
      (await _waitFor(
        settings,
        (state) => state.phase == SettingsPhase.ready,
      )).theme,
      ThemePreference.system,
    );
    await settings.setTheme(ThemePreference.dark);
    expect(settings.state.theme, ThemePreference.dark);

    final reopened = SettingsCubit(repo);
    addTearDown(reopened.close);
    expect(
      (await _waitFor(
        reopened,
        (state) => state.phase == SettingsPhase.ready,
      )).theme,
      ThemePreference.dark,
    );
  });
}
