import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theory.dart';
import '../../core/chart_transform.dart';
import '../../core/chart_history.dart';
import '../../core/chart_export.dart';
import '../../core/export_file.dart';
import '../screens.dart';
import '../state.dart';
import 'session.dart';
import 'song_sheet.dart';
import 'add_song_dialog.dart';
import '../../core/photo_chart.dart';
import '../../core/photo_import.dart';

class TransposeScreen extends ConsumerStatefulWidget {
  const TransposeScreen({super.key});
  @override
  ConsumerState<TransposeScreen> createState() => _TransposeScreenState();
}

class _TransposeScreenState extends ConsumerState<TransposeScreen> {
  final input = TextEditingController(), title = TextEditingController();
  String? output, error;
  bool busy = false;
  bool showChords = true;
  double songFontSize = 18;
  NewSong? pendingSong;
  ChartExportFormat exportFormat = ChartExportFormat.text;
  static const keys = [
    'C',
    'Cb',
    'C#',
    'Db',
    'D',
    'D#',
    'Eb',
    'E',
    'E#',
    'Fb',
    'F',
    'F#',
    'Gb',
    'G',
    'G#',
    'Ab',
    'A',
    'A#',
    'Bb',
    'B',
    'B#',
  ];
  TransposeDraft get draft => ref.read(transposeSessionProvider);
  TransposeSession get session => ref.read(transposeSessionProvider.notifier);
  @override
  void initState() {
    super.initState();
    input.text = draft.text;
    title.text = draft.title;
    WidgetsBinding.instance.addPostFrameCallback((_) => recoverPhoto());
  }

  Future<void> recoverPhoto() async {
    try {
      final scan = await ref.read(photoImporterProvider).recover();
      if (mounted &&
          scan != null &&
          ModalRoute.of(context)?.isCurrent == true) {
        await addSong(recovered: scan);
      }
    } on MissingPluginException {
      // Widget tests and older installations have no photo picker channel.
    } catch (_) {
      if (mounted) {
        notice(
          'An interrupted photo import could not be recovered. Choose the photo again in Add song.',
        );
      }
    }
  }

  Future<void> viewSourcePhoto(PhotoSource source) => perform(() async {
    final bytes = await ref.read(photoImporterProvider).load(source.id);
    if (bytes == null) {
      throw StateError('Original photo is unavailable on this device.');
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Original song photo'),
        content: SizedBox(
          width: 700,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 360,
                  child: InteractiveViewer(
                    child: Image.memory(
                      bytes,
                      cacheWidth: 1800,
                      errorBuilder: (_, _, _) =>
                          const Text('Photo could not be decoded.'),
                    ),
                  ),
                ),
                const Text('Original recognized text (before corrections)'),
                SelectableText(source.rawText),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  });

  void syncControllers() {
    if (input.text != draft.text) {
      input.value = TextEditingValue(
        text: draft.text,
        selection: TextSelection.collapsed(offset: draft.text.length),
      );
    }
    if (title.text != draft.title) title.text = draft.title;
  }

  void invalidate() {
    setState(() {
      output = null;
      error = null;
    });
  }

  void change(ChartOptions options) {
    session.edit(options: options);
    invalidate();
  }

  void notice(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> perform(Future<void> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : e is StateError
              ? e.message.toString()
              : 'Operation failed. Check storage or file access, then retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void transpose() {
    setState(() {
      try {
        output = draft.options.transform(draft.text);
        error = null;
      } on FormatException catch (e) {
        output = null;
        error = e.message;
      }
    });
  }

  Future<void> insertChord() async {
    final controller = TextEditingController(text: 'C');
    String? problem;
    final route = DialogRoute<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Insert chord above lyrics'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Chord',
              hintText: 'Am7, G/B, Dsus4',
              errorText: problem,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final chord = controller.text.trim();
                  if (chord != 'N.C.') ChordSymbol.parse(chord);
                  Navigator.pop(context, chord);
                } on FormatException catch (e) {
                  update(() => problem = e.message);
                }
              },
              child: const Text('Insert'),
            ),
          ],
        ),
      ),
    );
    final chord = await Navigator.of(context).push(route);
    await route.completed;
    controller.dispose();
    if (chord == null || !mounted) return;
    final selection = input.selection;
    final position = selection.isValid ? selection.start : input.text.length;
    final text = input.text.replaceRange(position, position, '[$chord]');
    if (text.length > 20000) {
      notice('Chart limit is 20,000 characters.');
      return;
    }
    input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: position + chord.length + 2),
    );
    session.edit(text: text);
    invalidate();
  }

  Future<void> save() => perform(() async {
    final current = draft;
    if (current.title.trim().isEmpty || current.title.length > 120) {
      throw const FormatException('Enter a title of 1–120 characters.');
    }
    if (current.text.trim().isEmpty) {
      throw const FormatException('Enter a chart before saving.');
    }
    final next = current.history == null
        ? ChartHistory.first(current.text, current.options)
        : current.history!.append(current.text, current.options);
    var id = current.projectId;
    if (id == null) {
      final project = ref
          .read(storeProvider)
          .create(current.title, '', chart: next);
      await ref.read(projectsProvider.notifier).save(project);
      id = project.id;
    } else {
      await ref
          .read(projectsProvider.notifier)
          .saveChart(id, next, expectedGeneration: current.generation);
    }
    session.committed(next, id);
    notice('Revision ${next.current.number} saved on this device');
  });

  Future<void> addSong({PhotoScan? recovered}) async {
    final importer = ref.read(photoImporterProvider);
    final song = await showDialog<NewSong>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddSongDialog(
        importer: importer,
        recovered: recovered,
        initial: pendingSong,
      ),
    );
    if (song == null || !mounted) return;
    pendingSong = song;
    await perform(() async {
      final history = ChartHistory.first(
        song.text,
        const ChartOptions(target: 'C'),
      );
      var project = ref
          .read(storeProvider)
          .create(song.title, '', chart: history);
      final scan = song.photo;
      if (scan != null) {
        await importer.retain(project.id, scan.bytes);
        project = project.copyWith(
          photoSource: PhotoSource(
            id: project.id,
            rawText: scan.rawText,
            engine: scan.engine,
          ),
        );
      }
      try {
        await ref.read(projectsProvider.notifier).save(project);
      } catch (_) {
        if (scan != null) await importer.remove(project.id);
        rethrow;
      }
      session.switchProject(project);
      pendingSong = null;
      if (!mounted) return;
      syncControllers();
      invalidate();
      notice('Song created and saved on this device');
    });
    if (mounted && pendingSong != null) {
      notice(
        'Song not saved. Add song will reopen your draft so you can retry.',
      );
    }
  }

  Future<void> moveHistory(ChartHistory history) => perform(() async {
    if (draft.dirty) {
      throw StateError(
        'Save your edits or undo them before changing saved revisions.',
      );
    }
    await ref
        .read(projectsProvider.notifier)
        .saveChart(
          draft.projectId!,
          history,
          expectedGeneration: draft.generation,
        );
    session.committed(history, draft.projectId!);
    if (!mounted) return;
    syncControllers();
    invalidate();
  });
  Future<void> importBackup() async {
    final controller = TextEditingController();
    String? problem;
    final route = DialogRoute<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Restore chart backup'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Paste a MusicMind JSON backup. A new project is created; existing projects stay intact.',
                  ),
                  TextField(
                    controller: controller,
                    minLines: 4,
                    maxLines: 10,
                    maxLength: 2000000,
                    decoration: const InputDecoration(labelText: 'Backup JSON'),
                  ),
                  if (problem != null) Text(problem!),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  parseChartBackup(controller.text);
                  Navigator.pop(context, controller.text);
                } on FormatException catch (e) {
                  setDialogState(() => problem = e.message);
                }
              },
              child: const Text('Restore as new project'),
            ),
          ],
        ),
      ),
    );
    final text = await Navigator.of(context).push(route);
    await route.completed;
    controller.dispose();
    if (text == null || !mounted) return;
    await perform(() async {
      final backup = parseChartBackup(text);
      final project = ref
          .read(storeProvider)
          .create(backup.title, '', chart: backup.history);
      await ref.read(projectsProvider.notifier).save(project);
      session.imported(project, backup.text, backup.options);
      syncControllers();
      invalidate();
      notice('Backup restored to a new project');
    });
  }

  @override
  void dispose() {
    input.dispose();
    title.dispose();
    super.dispose();
  }

  Widget dropdown<T>(
    String label,
    T value,
    List<T> values,
    String Function(T) name,
    void Function(T) changed, {
    double width = 210,
  }) => SizedBox(
    width: width,
    child: DropdownButtonFormField<T>(
      key: ValueKey('$label:$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final item in values)
          DropdownMenuItem(value: item, child: Text(name(item))),
      ],
      onChanged: busy ? null : (v) => changed(v as T),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final current = ref.watch(transposeSessionProvider);
    final projects = ref.watch(projectsProvider);
    final options = current.options;
    final history = current.history;
    final photoSource = projects
        .where((p) => p.id == current.projectId)
        .firstOrNull
        ?.photoSource;
    final projectExists =
        current.projectId == null ||
        projects.any((p) => p.id == current.projectId);
    final projectValue = projectExists ? current.projectId ?? '' : '';
    return PageBody(
      title: 'Chord Transposer',
      subtitle:
          'Transpose, compare and save your chart. Processing stays on this device.',
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: busy ? null : () => addSong(),
              icon: const Icon(Icons.library_music),
              label: const Text('Add song'),
            ),
            FilterChip(
              label: const Text('Show chords'),
              selected: showChords,
              onSelected: (value) => setState(() => showChords = value),
            ),
            if (photoSource != null)
              OutlinedButton.icon(
                onPressed: busy ? null : () => viewSourcePhoto(photoSource),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Original photo'),
              ),
            IconButton(
              tooltip: 'Smaller song text',
              onPressed: songFontSize <= 14
                  ? null
                  : () => setState(() => songFontSize -= 2),
              icon: const Icon(Icons.text_decrease),
            ),
            IconButton(
              tooltip: 'Larger song text',
              onPressed: songFontSize >= 30
                  ? null
                  : () => setState(() => songFontSize += 2),
              icon: const Icon(Icons.text_increase),
            ),
          ],
        ),
        Text(
          output == null ? 'Original song' : 'Transposed song',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        SongSheet(
          title: current.title,
          text: output ?? current.text,
          layout: options.layout,
          showChords: showChords,
          fontSize: songFontSize,
        ),
        if (photoSource != null)
          const Text(
            'The original photo stays on this device. Text and JSON exports include the chart, not the photo.',
          ),
        const SizedBox(height: 16),
        const Text(
          'Use chord symbols separated by spaces or bars; bracket chords inside lyrics: [C]Sing [G/B]along. For chord-over-lyric sheets choose alternating chord / lyric lines.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            dropdown<String>(
              'Project',
              projectValue,
              ['', ...projects.map((p) => p.id)],
              (id) => id.isEmpty
                  ? 'New chart'
                  : projects.firstWhere((p) => p.id == id).title,
              (id) {
                session.switchProject(
                  id.isEmpty ? null : projects.firstWhere((p) => p.id == id),
                );
                syncControllers();
                invalidate();
              },
              width: 260,
            ),
            OutlinedButton(
              onPressed: busy ? null : importBackup,
              child: const Text('Restore JSON backup'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: title,
          enabled: !busy && current.projectId == null,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'Chart title',
            helperText: 'Rename saved charts in My Projects.',
          ),
          onChanged: (text) {
            session.edit(title: text);
            invalidate();
          },
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            dropdown(
              'Source concert tonic',
              options.source,
              keys,
              (v) => v,
              (v) => change(options.copyWith(source: v)),
            ),
            dropdown(
              'Target concert tonic',
              options.target,
              keys,
              (v) => v,
              (v) => change(options.copyWith(target: v)),
            ),
            dropdown(
              'Key mode',
              options.mode,
              KeyMode.values,
              (v) => v.name,
              (v) => change(options.copyWith(mode: v)),
            ),
            dropdown(
              'Extra semitones',
              options.semitones,
              List.generate(49, (i) => i - 24),
              (v) => v > 0 ? '+$v' : '$v',
              (v) => change(options.copyWith(semitones: v)),
            ),
            dropdown(
              'Offset spelling',
              options.flats,
              [false, true],
              (v) => v ? 'Prefer flats' : 'Prefer sharps',
              (v) => change(options.copyWith(flats: v)),
            ),
            dropdown(
              'Notation',
              options.notation,
              ChartNotation.values,
              (v) => switch (v) {
                ChartNotation.symbols => 'Chord symbols',
                ChartNotation.roman => 'Roman numerals',
                ChartNotation.nashville => 'Nashville numbers',
              },
              (v) => change(options.copyWith(notation: v)),
            ),
            dropdown(
              'Chart layout',
              options.layout,
              ChartLayout.values,
              (v) => v == ChartLayout.inline
                  ? 'Inline / chord-only'
                  : 'Chord / lyric pairs',
              (v) => change(options.copyWith(layout: v)),
            ),
            dropdown(
              'Instrument',
              options.instrument,
              TransposingInstrument.values,
              (v) => v.label,
              (v) => change(options.copyWith(instrument: v)),
            ),
            dropdown(
              'Input pitches',
              options.input,
              PitchConvention.values,
              (v) => v.name,
              (v) => change(options.copyWith(input: v)),
            ),
            dropdown(
              'Output pitches',
              options.output,
              PitchConvention.values,
              (v) => v.name,
              (v) => change(options.copyWith(output: v)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (_) {
            try {
              return Text(
                'Input chart key: ${options.inputKey.tonic} ${options.mode.name}. Output chart key: ${options.outputKey.tonic} ${options.mode.name}. Chord symbols carry no octave.',
              );
            } on FormatException catch (e) {
              return Text(e.message);
            }
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: input,
          enabled: !busy,
          minLines: 5,
          maxLines: 12,
          maxLength: 20000,
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(
            labelText: 'Original chart',
            hintText:
                '[C]Your first lyric [G]line\n[Am]Your next lyric [F]line',
            helperText:
                'Place the cursor before a word, then insert a chord. Save revision adds the song to My Projects.',
          ),
          onChanged: (text) {
            session.edit(text: text);
            invalidate();
          },
        ),
        if (options.layout == ChartLayout.inline)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: busy ? null : insertChord,
              icon: const Icon(Icons.add),
              label: const Text('Insert chord at cursor'),
            ),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton(
              onPressed: busy || current.text.trim().isEmpty ? null : transpose,
              child: const Text('Transpose'),
            ),
            OutlinedButton(
              onPressed: busy || current.text.trim().isEmpty || !projectExists
                  ? null
                  : save,
              child: const Text('Save revision'),
            ),
            TextButton(
              onPressed: busy || !session.canUndo
                  ? null
                  : () {
                      session.undo();
                      syncControllers();
                      invalidate();
                    },
              child: const Text('Undo edit'),
            ),
            TextButton(
              onPressed: busy || !session.canRedo
                  ? null
                  : () {
                      session.redo();
                      syncControllers();
                      invalidate();
                    },
              child: const Text('Redo edit'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          current.dirty
              ? 'Unsaved edits. Drafts survive navigation in this session; save a revision before closing the app.'
              : history == null
              ? 'Not saved yet.'
              : 'Saved revision ${history.current.number} of ${history.revisions.length}. Original revision 1 is retained.',
        ),
        if (!projectExists)
          const Text(
            'This project was deleted. Export your draft and restore it as a new project.',
          ),
        if (history != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton(
                onPressed:
                    busy || current.dirty || !history.canUndo || !projectExists
                    ? null
                    : () => moveHistory(history.undo()),
                child: const Text('Undo saved revision'),
              ),
              OutlinedButton(
                onPressed:
                    busy || current.dirty || !history.canRedo || !projectExists
                    ? null
                    : () => moveHistory(history.redoRevision()),
                child: const Text('Redo saved revision'),
              ),
              dropdown(
                'Saved revision',
                history.active,
                List.generate(history.revisions.length, (i) => i),
                (i) => '${i + 1}${i == 0 ? ' (original)' : ''}',
                (i) {
                  if (current.dirty) {
                    notice(
                      'Save or undo your edits before loading a revision.',
                    );
                  } else {
                    moveHistory(history.select(i));
                  }
                },
              ),
            ],
          ),
        ],
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Semantics(liveRegion: true, child: Text(error!)),
          ),
        if (output != null) ...[
          const SizedBox(height: 24),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => perform(() async {
                        await Clipboard.setData(ClipboardData(text: output!));
                        notice('Chart copied');
                      }),
                child: const Text('Copy chart'),
              ),
              dropdown(
                'Export format',
                exportFormat,
                ChartExportFormat.values,
                (v) => switch (v) {
                  ChartExportFormat.text => 'Text (.txt)',
                  ChartExportFormat.chordPro => 'ChordPro (.cho)',
                  ChartExportFormat.backup => 'Backup (.json)',
                },
                (v) => setState(() => exportFormat = v),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () => perform(() async {
                        final file = createChartExport(
                          current.title,
                          current.text,
                          options,
                          exportFormat,
                          history: history,
                        );
                        if (utf8.encode(file.content).length > 2000000) {
                          throw const FormatException('Export exceeds 2 MB.');
                        }
                        notice(await saveChartFile(file));
                      }),
                child: const Text('Export file'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        const Text(
          'Roman/Nashville degrees use the selected key (natural-minor degrees in minor keys). Slash numbers identify bass scale degrees, not figured bass. ChordPro exports chord symbols; text exports the selected notation. Semitone shifts preserve chord classes, so ±12 gives the same symbols. Local storage is bounded to 40 revisions per project and 2 MB total; export JSON backups for portability.',
        ),
      ],
    );
  }
}
