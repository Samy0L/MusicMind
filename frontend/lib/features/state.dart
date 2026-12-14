import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';

import '../core/storage.dart';
import '../core/chart_history.dart';
import '../core/photo_import.dart';
import '../core/song_reading.dart';
import '../core/theory.dart';

final storeProvider = Provider<LocalStore>(
  (ref) => throw StateError('Store must be initialized.'),
);
final projectsProvider = NotifierProvider<Projects, List<MusicProject>>(
  Projects.new,
);

final songReadingsProvider =
    NotifierProvider<SongReadings, AsyncValue<Map<String, SongReading>>>(
      SongReadings.new,
    );

class SongReadings extends Notifier<AsyncValue<Map<String, SongReading>>> {
  Future<void> _pending = Future.value();
  SongReadingStore get _store =>
      SongReadingStore(ref.read(storeProvider).preferences);

  @override
  AsyncValue<Map<String, SongReading>> build() {
    try {
      return AsyncData(_store.read());
    } catch (error, stack) {
      return AsyncError(error, stack);
    }
  }

  // Serialize independent opens/key changes so a slower write cannot erase a
  // newer preference. Failed writes leave both the published state and data.
  Future<void> _change(
    Map<String, SongReading> Function(Map<String, SongReading>) update,
  ) {
    final result = _pending.then((_) async {
      final next = update(state.requireValue);
      await _store.write(next);
      state = AsyncData(Map.unmodifiable(next));
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> opened(String id, {DateTime? at}) => _change(
    (current) => {
      ...current,
      id: SongReading(
        openedAt: (at ?? DateTime.now()).toUtc(),
        tonic: current[id]?.tonic,
      ),
    },
  );

  Future<void> selectKey(String id, String tonic) {
    SpelledNote.parse(tonic);
    return _change(
      (current) => {
        ...current,
        id: SongReading(
          openedAt: current[id]?.openedAt ?? DateTime.now().toUtc(),
          tonic: tonic,
        ),
      },
    );
  }
}

class Projects extends Notifier<List<MusicProject>> {
  bool _writing = false;
  Future<void> _write(List<MusicProject> next) async {
    if (_writing) throw StateError('Another save is in progress. Retry.');
    _writing = true;
    try {
      await ref.read(storeProvider).writeProjects(next);
      state = next;
    } finally {
      _writing = false;
    }
  }

  @override
  List<MusicProject> build() => ref.read(storeProvider).readProjects();
  Future<void> save(MusicProject project) async {
    final previous = state.where((p) => p.id == project.id).firstOrNull;
    final saved = previous?.chart == null
        ? project
        : project.copyWith(chart: previous!.chart);
    final next = [saved, ...state.where((e) => e.id != project.id)];
    await _write(next);
  }

  Future<void> remove(String id) async {
    final source = state.where((p) => p.id == id).firstOrNull?.photoSource;
    final next = state.where((e) => e.id != id).toList();
    await _write(next);
    if (source != null && !next.any((p) => p.photoSource?.id == source.id)) {
      try {
        await ref.read(photoImporterProvider).remove(source.id);
      } catch (_) {
        /* Metadata deletion succeeded; a local orphan may remain. */
      }
    }
  }

  Future<void> saveChart(
    String projectId,
    ChartHistory chart, {
    required int expectedGeneration,
  }) async {
    final index = state.indexWhere((p) => p.id == projectId);
    if (index < 0) throw StateError('Project no longer exists.');
    final project = state[index];
    if ((project.chart?.generation ?? 0) != expectedGeneration) {
      throw StateError('Chart changed. Reload the project before saving.');
    }
    final previous = project.chart;
    if (chart.generation != expectedGeneration + 1 ||
        (previous != null &&
            (chart.revisions.length < previous.revisions.length ||
                chart.revisions.length > previous.revisions.length + 1 ||
                List.generate(
                  previous.revisions.length,
                  (i) =>
                      jsonEncode(previous.revisions[i].toJson()) !=
                      jsonEncode(chart.revisions[i].toJson()),
                ).any((changed) => changed)))) {
      throw StateError('Saved revisions cannot be replaced or removed.');
    }
    await _write([
      for (final p in state)
        if (p.id == projectId) p.copyWith(chart: chart) else p,
    ]);
  }
}

final settingsProvider = NotifierProvider<Preferences, AppSettings>(
  Preferences.new,
);

class Preferences extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(storeProvider).readSettings();
  Future<void> save(AppSettings value) async {
    await ref.read(storeProvider).writeSettings(value);
    state = value;
  }
}
