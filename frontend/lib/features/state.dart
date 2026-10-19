import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage.dart';

final storeProvider = Provider<LocalStore>(
  (ref) => throw StateError('Store must be initialized.'),
);
final projectsProvider = NotifierProvider<Projects, List<MusicProject>>(
  Projects.new,
);

class Projects extends Notifier<List<MusicProject>> {
  @override
  List<MusicProject> build() => ref.read(storeProvider).readProjects();
  Future<void> save(MusicProject project) async {
    final next = [project, ...state.where((e) => e.id != project.id)];
    await ref.read(storeProvider).writeProjects(next);
    state = next;
  }

  Future<void> remove(String id) async {
    final next = state.where((e) => e.id != id).toList();
    await ref.read(storeProvider).writeProjects(next);
    state = next;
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
