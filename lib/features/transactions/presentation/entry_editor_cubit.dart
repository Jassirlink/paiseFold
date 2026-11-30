import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/ledger_entry.dart';
import '../domain/transaction_repository.dart';

enum EditorPhase { loading, loadFailed, ready, saving, deleting, finished }

final class EntryEditorState {
  const EntryEditorState(this.phase, {this.categories = const [], this.error});

  final EditorPhase phase;
  final List<LedgerCategory> categories;
  final String? error;

  bool get isBusy =>
      phase == EditorPhase.saving || phase == EditorPhase.deleting;
}

final class EntryEditorCubit extends Cubit<EntryEditorState> {
  EntryEditorCubit(this._repository)
    : super(const EntryEditorState(EditorPhase.loading)) {
    unawaited(loadCategories());
  }

  final TransactionRepository _repository;

  Future<void> loadCategories() async {
    emit(const EntryEditorState(EditorPhase.loading));
    try {
      final categories = await _repository.loadCategories();
      if (!isClosed) {
        emit(EntryEditorState(EditorPhase.ready, categories: categories));
      }
    } catch (_) {
      if (!isClosed) emit(const EntryEditorState(EditorPhase.loadFailed));
    }
  }

  Future<bool> save(EntryDraft draft, {String? existingId}) => _perform(
    EditorPhase.saving,
    'Couldn’t save this transaction. Try again.',
    () => existingId == null
        ? _repository.add(draft)
        : _repository.update(existingId, draft),
  );

  Future<bool> delete(String id) => _perform(
    EditorPhase.deleting,
    'Couldn’t delete this transaction. Try again.',
    () => _repository.delete(id),
  );

  Future<bool> _perform(
    EditorPhase phase,
    String error,
    Future<void> Function() write,
  ) async {
    if (state.phase != EditorPhase.ready) return false;
    final categories = state.categories;
    emit(EntryEditorState(phase, categories: categories));
    try {
      await write();
      if (!isClosed) {
        emit(EntryEditorState(EditorPhase.finished, categories: categories));
      }
      return true;
    } catch (_) {
      if (!isClosed) {
        emit(
          EntryEditorState(
            EditorPhase.ready,
            categories: categories,
            error: error,
          ),
        );
      }
      return false;
    }
  }
}
