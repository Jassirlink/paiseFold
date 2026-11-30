import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisafold/core/theme/fold_theme.dart';
import 'package:paisafold/core/utils/ledger_date.dart';
import 'package:paisafold/features/transactions/domain/ledger_entry.dart';
import 'package:paisafold/features/transactions/presentation/entry_editor_cubit.dart';
import 'package:paisafold/features/transactions/presentation/entry_editor_screen.dart';

import '../support/editor_test_repository.dart';

void main() {
  testWidgets(
    'validates amount and category with large text and keyboard insets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final repository = EditorTestRepository();

      await tester.pumpWidget(
        MaterialApp(
          theme: FoldTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<EditorResult>(
                    builder: (_) => BlocProvider(
                      create: (_) => EntryEditorCubit(repository),
                      child: const EntryEditorScreen(),
                    ),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();

      final save = find.text('Save transaction');
      final amount = find.byKey(const Key('entry-amount'));
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Enter an amount.'), findsOneWidget);
      expect(find.text('Choose a category.'), findsOneWidget);
      expect(repository.drafts, isEmpty);

      await tester.ensureVisible(amount);
      await tester.enterText(amount, '12.333');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        find.text('Use digits and up to two decimal places.'),
        findsOneWidget,
      );
      expect(repository.drafts, isEmpty);

      await tester.enterText(amount, '125.50');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final category = find.text('Select a category');
      await tester.ensureVisible(category);
      await tester.pumpAndSettle();
      expect(
        category.hitTestable(),
        findsOneWidget,
        reason:
            'The category should be tappable after dismissing the keyboard.',
      );
      await tester.tap(category);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('Open editor'), findsOneWidget);
      final entry = repository.drafts.single;
      expect(entry.amountPaise, 12550);
      expect(entry.kind, EntryKind.expense);
      expect(entry.categoryId, 'food');
      expect(entry.date, LedgerDate.fromDateTime(DateTime.now()));
      expect(tester.takeException(), isNull);
    },
  );
}
