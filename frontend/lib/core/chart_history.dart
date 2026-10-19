import 'chart_transform.dart';

class ChartRevision {
  ChartRevision({
    required this.number,
    required this.parent,
    required this.text,
    required this.options,
    required this.rendered,
    required this.createdAt,
  });
  final int number;
  final int? parent;
  final String text, rendered;
  final ChartOptions options;
  final DateTime createdAt;
  Map<String, dynamic> toJson() => {
    'number': number,
    'parent': parent,
    'text': text,
    'options': options.toJson(),
    'rendered': rendered,
    'createdAt': createdAt.toIso8601String(),
  };
  factory ChartRevision.fromJson(Map<String, dynamic> json) {
    final text = json['text'] as String;
    final rendered = json['rendered'] as String;
    if (text.length > 20000 || rendered.length > 200000) {
      throw const FormatException('Chart revision exceeds limits.');
    }
    return ChartRevision(
      number: json['number'] as int,
      parent: json['parent'] as int?,
      text: text,
      options: ChartOptions.fromJson(json['options'] as Map<String, dynamic>),
      rendered: rendered,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

/// Bounded immutable text revisions; moving the cursor never destroys a branch.
class ChartHistory {
  ChartHistory({
    required List<ChartRevision> revisions,
    required this.active,
    required this.generation,
    List<int> redo = const [],
  }) : revisions = List.unmodifiable(revisions),
       redo = List.unmodifiable(redo) {
    if (revisions.isEmpty ||
        revisions.length > 40 ||
        active < 0 ||
        active >= revisions.length ||
        generation < 1) {
      throw const FormatException('Invalid chart history.');
    }
    for (var i = 0; i < revisions.length; i++) {
      final r = revisions[i];
      if (r.number != i + 1 ||
          (i == 0
              ? r.parent != null
              : r.parent == null || r.parent! < 0 || r.parent! >= i)) {
        throw const FormatException('Invalid revision lineage.');
      }
    }
    var parent = active;
    for (final index in redo.reversed) {
      if (index < 0 ||
          index >= revisions.length ||
          revisions[index].parent != parent) {
        throw const FormatException('Invalid redo history.');
      }
      parent = index;
    }
  }
  final List<ChartRevision> revisions;
  final int active, generation;
  final List<int> redo;
  ChartRevision get current => revisions[active];
  bool get canUndo => current.parent != null;
  bool get canRedo => redo.isNotEmpty;
  static ChartHistory first(String text, ChartOptions options) => ChartHistory(
    revisions: [
      ChartRevision(
        number: 1,
        parent: null,
        text: text,
        options: options,
        rendered: options.transform(text),
        createdAt: DateTime.now().toUtc(),
      ),
    ],
    active: 0,
    generation: 1,
  );
  ChartHistory append(String text, ChartOptions options) {
    if (revisions.length >= 40) {
      throw const FormatException(
        'This chart has 40 revisions. Export a backup and continue in a new project.',
      );
    }
    return ChartHistory(
      revisions: [
        ...revisions,
        ChartRevision(
          number: revisions.length + 1,
          parent: active,
          text: text,
          options: options,
          rendered: options.transform(text),
          createdAt: DateTime.now().toUtc(),
        ),
      ],
      active: revisions.length,
      generation: generation + 1,
    );
  }

  ChartHistory undo() => !canUndo
      ? this
      : ChartHistory(
          revisions: revisions,
          active: current.parent!,
          generation: generation + 1,
          redo: [...redo, active],
        );
  ChartHistory redoRevision() => !canRedo
      ? this
      : ChartHistory(
          revisions: revisions,
          active: redo.last,
          generation: generation + 1,
          redo: redo.sublist(0, redo.length - 1),
        );
  ChartHistory select(int index) => ChartHistory(
    revisions: revisions,
    active: index,
    generation: generation + 1,
  );
  Map<String, dynamic> toJson() => {
    'schema': 1,
    'active': active,
    'generation': generation,
    'redo': redo,
    'revisions': revisions.map((r) => r.toJson()).toList(),
  };
  factory ChartHistory.fromJson(Map<String, dynamic> json) {
    if (json['schema'] != 1) {
      throw const FormatException('Unsupported chart schema.');
    }
    return ChartHistory(
      revisions: (json['revisions'] as List)
          .map((r) => ChartRevision.fromJson(r as Map<String, dynamic>))
          .toList(),
      active: json['active'] as int,
      generation: json['generation'] as int,
      redo: (json['redo'] as List).cast<int>(),
    );
  }
}
