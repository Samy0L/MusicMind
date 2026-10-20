import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/features/transpose/screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';

void main() {
  testWidgets(
    'add song inserts a validated chord at the lyric cursor and saves',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const MaterialApp(home: Scaffold(body: TransposeScreen())),
        ),
      );
      await tester.tap(find.text('Add song'));
      await tester.pumpAndSettle();
      expect(find.text('Add a song'), findsOneWidget);
      await tester.tap(find.text('Create song'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a song title of 1–120 characters.'),
        findsOneWidget,
      );
      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogFields.first, 'New song');
      await tester.enterText(dialogFields.last, '[C]First line');
      await tester.tap(find.text('Create song'));
      await tester.pumpAndSettle();
      expect(store.readProjects().single.title, 'New song');
      final field = find.byType(TextField).last;
      await tester.enterText(field, 'Sing along');
      final controller = tester.widget<TextField>(field).controller!;
      controller.selection = const TextSelection.collapsed(offset: 5);
      await tester.ensureVisible(find.text('Insert chord at cursor'));
      await tester.tap(find.text('Insert chord at cursor'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'invalid');
      await tester.tap(find.text('Insert'));
      await tester.pumpAndSettle();
      expect(find.text('Insert chord above lyrics'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'G/B');
      await tester.tap(find.text('Insert'));
      await tester.pumpAndSettle();
      expect(controller.text, 'Sing [G/B]along');
      await tester.ensureVisible(find.text('Save revision'));
      await tester.tap(find.text('Save revision'));
      await tester.pumpAndSettle();
      expect(
        store.readProjects().single.chart!.current.text,
        'Sing [G/B]along',
      );
      await tester.ensureVisible(find.text('Add song'));
      await tester.tap(find.text('Add song'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(store.readProjects(), hasLength(1));
      expect(controller.text, 'Sing [G/B]along');
      await tester.ensureVisible(find.text('Add song'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add song'));
      await tester.pumpAndSettle();
      await tester.enterText(dialogFields.first, 'Second song');
      await tester.enterText(dialogFields.last, '[Am]Another line');
      await tester.tap(find.text('Create song'));
      await tester.pumpAndSettle();
      expect(store.readProjects(), hasLength(2));
      expect(
        store
            .readProjects()
            .firstWhere((p) => p.title == 'New song')
            .chart!
            .current
            .text,
        'Sing [G/B]along',
      );
      expect(controller.text, '[Am]Another line');
    },
  );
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
