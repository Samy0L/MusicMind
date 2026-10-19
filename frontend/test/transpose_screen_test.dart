import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/features/transpose/screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';

void main() {
  testWidgets('save corrections, undo revisions, reopen and retain original', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const MaterialApp(home: Scaffold(body: TransposeScreen())),
      ),
    );
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextField).last, '[C]First [G/B]line');
    await tester.pump();
    await tap('Save revision');
    expect(store.readProjects().single.chart!.current.number, 1);
    await tester.enterText(
      find.byType(TextField).last,
      '[Cmaj7]First [G7/B]line',
    );
    await tester.pump();
    await tap('Save revision');
    expect(store.readProjects().single.chart!.current.number, 2);
    await tap('Undo saved revision');
    expect(store.readProjects().single.chart!.current.number, 1);
    await tap('Redo saved revision');
    expect(store.readProjects().single.chart!.current.number, 2);
    expect(
      store.readProjects().single.chart!.revisions.first.text,
      '[C]First [G/B]line',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final reloaded = LocalStore(
      await SharedPreferences.getInstance(),
    ).readProjects().single;
    expect(reloaded.chart!.current.text, '[Cmaj7]First [G7/B]line');
    expect(tester.takeException(), isNull);
  });
  testWidgets('transpose retains original and invalidates stale results', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const MaterialApp(home: Scaffold(body: TransposeScreen())),
      ),
    );
    await tester.enterText(find.byType(TextField).last, 'Cmaj7 G/B');
    await tester.pump();
    await tester.ensureVisible(find.text('Transpose'));
    await tester.tap(find.text('Transpose'));
    await tester.pump();
    expect(find.text('Dmaj7 A/C#'), findsOneWidget);
    expect(find.text('Cmaj7 G/B'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Cinvalid');
    await tester.pump();
    expect(find.text('Dmaj7 A/C#'), findsNothing);
    await tester.ensureVisible(find.text('Transpose'));
    await tester.tap(find.text('Transpose'));
    await tester.pump();
    expect(find.text('Unsupported chord suffix in Cinvalid'), findsOneWidget);
  });
}
