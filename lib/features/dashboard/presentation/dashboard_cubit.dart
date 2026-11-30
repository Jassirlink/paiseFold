import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/ledger_date.dart';
import '../domain/dashboard_repository.dart';

typedef DashboardState = ({
  LedgerMonth month,
  MonthOverview? overview,
  bool failed,
});

final class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._repository, LedgerMonth month)
    : super((month: month, overview: null, failed: false)) {
    _watch(month);
  }

  final DashboardRepository _repository;
  StreamSubscription<MonthOverview>? _subscription;

  void selectMonth(LedgerMonth month) {
    if (state.month != month) _watch(month);
  }

  void retry() => _watch(state.month);

  void _watch(LedgerMonth month) {
    unawaited(_subscription?.cancel());
    emit((month: month, overview: null, failed: false));
    _subscription = _repository
        .watchMonth(month)
        .listen(
          (overview) => emit((month: month, overview: overview, failed: false)),
          onError: (Object error) =>
              emit((month: month, overview: null, failed: true)),
        );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
