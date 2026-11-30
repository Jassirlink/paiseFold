import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/ledger_date.dart';
import '../domain/ledger_entry.dart';
import '../domain/transaction_repository.dart';

typedef _HistoryResults = ({List<LedgerEntry>? entries, bool failed});
typedef _Catalog = ({List<LedgerCategory>? categories, bool failed});

typedef HistoryState = ({
  HistoryFilter filter,
  _HistoryResults results,
  _Catalog catalog,
});

final class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repository, LedgerMonth month)
    : super((
        filter: (month: month, kind: null, categoryId: null, search: ''),
        results: (entries: null, failed: false),
        catalog: (categories: null, failed: false),
      )) {
    _watch(state.filter);
    unawaited(loadCategories());
  }

  final TransactionRepository _repository;
  StreamSubscription<List<LedgerEntry>>? _subscription;

  void selectMonth(LedgerMonth month) => _setFilter((
    month: month,
    kind: state.filter.kind,
    categoryId: state.filter.categoryId,
    search: state.filter.search,
  ));

  void showMonth(LedgerMonth month) =>
      _setFilter((month: month, kind: null, categoryId: null, search: ''));

  void selectKind(EntryKind? kind) {
    var categoryId = state.filter.categoryId;
    if (kind != null &&
        state.catalog.categories?.any(
              (category) => category.id == categoryId && category.kind == kind,
            ) !=
            true) {
      categoryId = null;
    }
    _setFilter((
      month: state.filter.month,
      kind: kind,
      categoryId: categoryId,
      search: state.filter.search,
    ));
  }

  void selectCategory(String? id) => _setFilter((
    month: state.filter.month,
    kind: state.filter.kind,
    categoryId: id,
    search: state.filter.search,
  ));

  void search(String text) => _setFilter((
    month: state.filter.month,
    kind: state.filter.kind,
    categoryId: state.filter.categoryId,
    search: text,
  ));

  void retry() => _watch(state.filter);

  Future<void> loadCategories() async {
    emit((
      filter: state.filter,
      results: state.results,
      catalog: (categories: null, failed: false),
    ));
    try {
      final categories = await _repository.loadCategories();
      if (isClosed) return;
      emit((
        filter: state.filter,
        results: state.results,
        catalog: (categories: categories, failed: false),
      ));
    } catch (_) {
      if (isClosed) return;
      emit((
        filter: state.filter,
        results: state.results,
        catalog: (categories: null, failed: true),
      ));
    }
  }

  void _setFilter(HistoryFilter filter) {
    if (filter != state.filter) _watch(filter);
  }

  void _watch(HistoryFilter filter) {
    unawaited(_subscription?.cancel());
    emit((
      filter: filter,
      results: (entries: null, failed: false),
      catalog: state.catalog,
    ));
    _subscription = _repository
        .watchEntries(filter)
        .listen(
          (entries) => emit((
            filter: filter,
            results: (entries: entries, failed: false),
            catalog: state.catalog,
          )),
          onError: (Object error) => emit((
            filter: filter,
            results: (entries: null, failed: true),
            catalog: state.catalog,
          )),
        );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
