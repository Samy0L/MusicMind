import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/chart_history.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/chart_export.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/transpose/session.dart';

class FailingStore extends LocalStore {
  FailingStore(super.preferences);
  @override
  Future<void> writeProjects(List<MusicProject> projects) async =>
      throw StateError('Storage unavailable');
}

void main() {
  const options = ChartOptions();
  test(
    'project size limits reject writes without touching saved data',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final original = store.create('Original', '');
      await store.writeProjects([original]);
      var history = ChartHistory.first('[C]${'x' * 19990}', options);
      for (var i = 1; i < 30; i++) {
        history = history.append('[G]${'x' * 19990}', options);
      }
      await expectLater(
        store.writeProjects([
          store.create('Large one', '', chart: history),
          store.create('Large two', '', chart: history),
        ]),
        throwsFormatException,
      );
      expect(store.readProjects().single.id, original.id);
    },
  );
  test(
    'saved revision originals cannot be replaced by a later write',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final first = ChartHistory.first('C', options);
      final project = store.create('Original', '', chart: first);
      await store.writeProjects([project]);
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      final replacement = ChartHistory.first('G', options).append('F', options);
      await expectLater(
        container
            .read(projectsProvider.notifier)
            .saveChart(project.id, replacement, expectedGeneration: 1),
        throwsStateError,
      );
      expect(store.readProjects().single.chart!.revisions.first.text, 'C');
      await container
          .read(projectsProvider.notifier)
          .save(project.copyWith(title: 'Metadata edit'));
      expect(store.readProjects().single.chart!.revisions.first.text, 'C');
    },
  );
  test('revision undo/redo, branching and serialization retain originals', () {
    final first = ChartHistory.first('C G/B', options);
    final second = first.append('Cmaj7 G7/B', options);
    final undone = second.undo();
    expect(undone.current.text, 'C G/B');
    expect(undone.redoRevision().current.text, 'Cmaj7 G7/B');
    final branch = undone.append('Am F', options);
    expect(branch.revisions.length, 3);
    expect(branch.revisions[1].text, 'Cmaj7 G7/B');
    expect(branch.current.parent, 0);
    expect(branch.canRedo, isFalse);
    expect(first.revisions.length, 1);
    expect(() => branch.revisions.clear(), throwsUnsupportedError);
    final decoded = ChartHistory.fromJson(
      jsonDecode(jsonEncode(branch.toJson())) as Map<String, dynamic>,
    );
    expect(decoded.toJson(), branch.toJson());
    expect(decoded.select(1).current.text, 'Cmaj7 G7/B');
  });
  test('history capacity and malformed lineage fail without mutation', () {
    var history = ChartHistory.first('C', options);
    for (var i = 1; i < 40; i++) {
      history = history.append('G', options);
    }
    expect(() => history.append('F', options), throwsFormatException);
    expect(history.revisions.first.text, 'C');
    final json = history.toJson();
    json['active'] = 99;
    expect(() => ChartHistory.fromJson(json), throwsFormatException);
    final badParent = history.toJson();
    (badParent['revisions'] as List)[1]['parent'] = 39;
    expect(() => ChartHistory.fromJson(badParent), throwsFormatException);
  });
  test(
    'save, reload, metadata edit, duplicate and deletion preserve chart ownership',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      final projects = container.read(projectsProvider.notifier);
      final project = store.create('Song', 'Verse');
      await projects.save(project);
      final history = ChartHistory.first('C', options);
      await projects.saveChart(project.id, history, expectedGeneration: 0);
      expect(store.readProjects().single.chart!.current.rendered, 'D');
      await expectLater(
        projects.saveChart(
          project.id,
          history.append('F', options),
          expectedGeneration: 0,
        ),
        throwsStateError,
      );
      final loaded = store.readProjects().single;
      await projects.save(loaded.copyWith(title: 'Renamed'));
      final duplicate = store.create('Copy', '', chart: loaded.chart);
      await projects.save(duplicate);
      await projects.remove(project.id);
      expect(store.readProjects().single.id, duplicate.id);
      expect(store.readProjects().single.chart!.revisions.first.text, 'C');
      await expectLater(
        projects.saveChart(project.id, history, expectedGeneration: 1),
        throwsStateError,
      );
    },
  );
  test(
    'failed persistence does not advance provider or revision state',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final originalStore = LocalStore(preferences);
      final project = originalStore.create('Song', '');
      await originalStore.writeProjects([project]);
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(FailingStore(preferences))],
      );
      addTearDown(container.dispose);
      await expectLater(
        container
            .read(projectsProvider.notifier)
            .saveChart(
              project.id,
              ChartHistory.first('C', options),
              expectedGeneration: 0,
            ),
        throwsStateError,
      );
      expect(container.read(projectsProvider).single.chart, isNull);
      expect(originalStore.readProjects().single.chart, isNull);
    },
  );
  test(
    'legacy project data loads and corrupt chart data is not overwritten',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final legacy = store.create('Legacy', '').toJson()..remove('chart');
      await store.preferences.setString(
        LocalStore.projectsKey,
        jsonEncode([legacy]),
      );
      expect(store.readProjects().single.chart, isNull);
      legacy['chart'] = {'schema': 999};
      final corrupt = jsonEncode([legacy]);
      await store.preferences.setString(LocalStore.projectsKey, corrupt);
      expect(store.readProjects, throwsFormatException);
      expect(store.preferences.getString(LocalStore.projectsKey), corrupt);
    },
  );
  test(
    'draft sessions, edit undo and project switching retain unsaved text',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final session = container.read(transposeSessionProvider.notifier);
      session.edit(text: 'C');
      session.edit(text: 'C G');
      session.undo();
      expect(container.read(transposeSessionProvider).text, 'C');
      session.redo();
      expect(container.read(transposeSessionProvider).text, 'C G');
      final project = MusicProject(
        id: 'one',
        title: 'Saved',
        description: '',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        chart: ChartHistory.first('Am', options),
      );
      session.switchProject(project);
      session.edit(text: 'Am F');
      session.switchProject(null);
      expect(container.read(transposeSessionProvider).text, 'C G');
      session.switchProject(project);
      expect(container.read(transposeSessionProvider).text, 'Am F');
    },
  );
  test('backup export restores all branches and pending draft separately', () {
    final history = ChartHistory.first(
      '[C]Words',
      options,
    ).append('[G]More', options).undo().append('[Am]Last', options);
    final file = createChartExport(
      'My song',
      '[F]Draft',
      options,
      ChartExportFormat.backup,
      history: history,
    );
    final backup = parseChartBackup(file.content);
    expect(backup.history.toJson(), history.toJson());
    expect(backup.text, '[F]Draft');
    expect(backup.title, 'My song');
    expect(() => parseChartBackup('{broken'), throwsFormatException);
    expect(() => parseChartBackup('{"format":"other"}'), throwsFormatException);
    final corrupt = jsonDecode(file.content) as Map<String, dynamic>;
    corrupt['draft']['text'] = 'Unsupported';
    expect(() => parseChartBackup(jsonEncode(corrupt)), throwsFormatException);
  });
  test(
    'text and ChordPro exports carry pitch convention and actual chords',
    () {
      const roman = ChartOptions(notation: ChartNotation.roman);
      final text = createChartExport(
        'Song',
        '[C]Hello [G/B]world',
        roman,
        ChartExportFormat.text,
      );
      expect(text.content, contains('[I]Hello [V/VII]world'));
      final pro = createChartExport(
        'Song',
        '[C]Hello [G/B]world',
        roman,
        ChartExportFormat.chordPro,
      );
      expect(pro.content, contains('[D]Hello [A/C#]world'));
      expect(pro.content, contains('{key: D}'));
      final lines = createChartExport(
        'Song',
        'C     G\nHello world',
        const ChartOptions(layout: ChartLayout.chordLines),
        ChartExportFormat.chordPro,
      );
      expect(lines.content, contains('[D]Hello [A]world'));
      final filename = createChartExport(
        '../bad {name}\n',
        'C',
        options,
        ChartExportFormat.text,
      ).filename;
      expect(filename.contains('/'), isFalse);
      expect(filename.contains('\n'), isFalse);
    },
  );
}
