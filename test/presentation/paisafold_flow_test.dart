import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:paisafold/app/paisa_fold_app.dart';
import 'package:paisafold/core/database/ledger_database.dart';
import 'package:paisafold/core/di/dependencies.dart';

void main() {
  testWidgets(
    'adds, edits and deletes entries and reopens the file through the app',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(460, 920);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final temporary = Directory.systemTemp.createTempSync('paisafold_flow_');
      final file = File.fromUri(temporary.uri.resolve('ledger.sqlite'));
      GetIt? services;
      Future<void> launch() async {
        final database = LedgerDatabase(NativeDatabase(file));
        services = configureDependencies(database: database);
        await tester.runAsync(() => database.select(database.categories).get());
        await tester.pumpWidget(
          PaisaFoldApp(services: services!, version: '0.1.0 (1)'),
        );
        await tester.pumpAndSettle();
      }

      Future<void> stop() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        final closing = services!.reset();
        services = null;
        await tester.pump(const Duration(milliseconds: 100));
        await closing;
      }

      Future<void> tapText(String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      final amount = find.byKey(const Key('entry-amount'));
      try {
        await launch();
        expect(find.text('No transactions this month'), findsOneWidget);

        await tapText('Add your first entry');
        await tapText('Income');
        await tester.enterText(amount, '65000.50');
        await tester.pumpAndSettle();
        await tapText('Select a category');
        await tapText('Salary');
        await tapText('Save transaction');

        await tapText('Add transaction');
        await tester.enterText(amount, '125.50');
        await tester.pumpAndSettle();
        await tapText('Select a category');
        await tapText('Food');
        await tapText('Save transaction');
        expect(find.text('₹64,875.00'), findsOneWidget);

        await tapText('Transactions');
        expect(find.text('Salary'), findsOneWidget);
        await tapText('Food');
        final input = tester.widget<EditableText>(
          find.descendant(of: amount, matching: find.byType(EditableText)),
        );
        expect(input.controller.text, '125.50');
        await tester.enterText(amount, '150.25');
        await tapText('Save changes');
        expect(find.text('−₹150.25'), findsOneWidget);
        await tapText('Home');
        expect(find.text('₹64,850.25'), findsOneWidget);

        await tapText('Food');
        await tester.tap(find.byTooltip('Delete transaction'));
        await tester.pumpAndSettle();
        expect(find.text('Delete transaction?'), findsOneWidget);
        await tapText('Delete');
        expect(find.text('Food'), findsNothing);
        expect(find.text('Salary'), findsOneWidget);

        await tapText('Settings');
        await tapText('Dark');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        await stop();

        await launch();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        expect(find.text('₹65,000.50'), findsNWidgets(2));
        expect(find.text('Salary'), findsOneWidget);
        expect(find.text('Food'), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        if (services != null) await stop();
        temporary.deleteSync(recursive: true);
      }
    },
  );
}
