import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/chart_history.dart';
import '../../core/chart_transform.dart';
import '../../core/storage.dart';

class TransposeDraft {
  const TransposeDraft({
    this.text = '',
    this.title = 'Untitled chart',
    this.options = const ChartOptions(),
    this.projectId,
    this.history,
    this.dirty = false,
  });
  final String text, title;
  final ChartOptions options;
  final String? projectId;
  final ChartHistory? history;
  final bool dirty;
  int get generation => history?.generation ?? 0;
  TransposeDraft renamed(String value) => TransposeDraft(
    text: text,
    title: value,
    options: options,
    projectId: projectId,
    history: history,
    dirty: dirty,
  );
  TransposeDraft edit({String? text, String? title, ChartOptions? options}) =>
      TransposeDraft(
        text: text ?? this.text,
        title: title ?? this.title,
        options: options ?? this.options,
        projectId: projectId,
        history: history,
        dirty: true,
      );
  TransposeDraft withHistory(ChartHistory value, {String? projectId}) =>
      TransposeDraft(
        title: title,
        text: value.current.text,
        options: value.current.options,
        projectId: projectId ?? this.projectId,
        history: value,
      );
}

final transposeSessionProvider =
    NotifierProvider<TransposeSession, TransposeDraft>(TransposeSession.new);

class TransposeSession extends Notifier<TransposeDraft> {
  final _drafts = <String, TransposeDraft>{};
  final _undo = <String, List<TransposeDraft>>{};
  final _redo = <String, List<TransposeDraft>>{};
  String get _key => state.projectId ?? '__new';
  @override
  TransposeDraft build() => const TransposeDraft();
  bool get canUndo => (_undo[_key]?.isNotEmpty ?? false);
  bool get canRedo => (_redo[_key]?.isNotEmpty ?? false);
  void edit({String? text, String? title, ChartOptions? options}) {
    final stack = _undo.putIfAbsent(_key, () => []);
    stack.add(state);
    if (stack.length > 100) stack.removeAt(0);
    _redo[_key] = [];
    state = state.edit(text: text, title: title, options: options);
  }

  void undo() {
    if (!canUndo) return;
    _redo.putIfAbsent(_key, () => []).add(state);
    state = _undo[_key]!.removeLast();
  }

  void redo() {
    if (!canRedo) return;
    _undo.putIfAbsent(_key, () => []).add(state);
    state = _redo[_key]!.removeLast();
  }

  void switchProject(MusicProject? project) {
    _drafts[_key] = state;
    final key = project?.id ?? '__new';
    state =
        _drafts[key] ??
        TransposeDraft(
          projectId: project?.id,
          title: project?.title ?? 'Untitled chart',
          history: project?.chart,
          text: project?.chart?.current.text ?? '',
          options: project?.chart?.current.options ?? const ChartOptions(),
        );
    if (project != null) state = state.renamed(project.title);
  }

  void committed(ChartHistory history, String projectId) {
    final oldKey = _key;
    state = state.withHistory(history, projectId: projectId);
    _drafts.remove(oldKey);
    _undo.remove(oldKey);
    _redo.remove(oldKey);
    _undo.remove(projectId);
    _redo.remove(projectId);
  }

  void imported(MusicProject project, String text, ChartOptions options) {
    switchProject(project);
    edit(text: text, options: options);
  }
}
