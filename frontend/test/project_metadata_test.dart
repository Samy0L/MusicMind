import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/chart_history.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/photo_chart.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/screens.dart';
import 'package:musicmind/features/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'project rename and duplicate preserve chart and photo provenance',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final history = ChartHistory.first(
        '[C]Dimineață [G/B]senină',
        const ChartOptions(source: 'C', target: 'D'),
      ).append('[Cmaj7]Dimineață [G/B]senină', const ChartOptions()).undo();
      const source = PhotoSource(
        id: 'original-photo',
        rawText: 'C G/B\nDimineață senină',
        engine: 'synthetic OCR fixture',
      );
      final project = store.create(
        'Original',
        'Original description',
        chart: history,
        photoSource: source,
      );
      await store.writeProjects([project]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const MaterialApp(home: Scaffold(body: ProjectsScreen())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Original'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.first, 'Renamed song');
      await tester.enterText(fields.last, 'Edited description');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final renamed = store.readProjects().single;
      expect(renamed.id, project.id);
      expect(renamed.title, 'Renamed song');
      expect(renamed.description, 'Edited description');
      expect(renamed.createdAt, project.createdAt);
      expect(renamed.chart!.toJson(), history.toJson());
      expect(renamed.photoSource!.toJson(), source.toJson());

      await tester.tap(find.byTooltip('Project actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();

      final saved = store.readProjects();
      expect(saved, hasLength(2));
      final duplicate = saved.singleWhere((p) => p.id != project.id);
      expect(duplicate.title, 'Renamed song (copy)');
      expect(duplicate.description, renamed.description);
      expect(duplicate.chart!.toJson(), history.toJson());
      expect(duplicate.photoSource!.toJson(), source.toJson());
      expect(
        saved.singleWhere((p) => p.id == project.id).photoSource!.toJson(),
        source.toJson(),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
