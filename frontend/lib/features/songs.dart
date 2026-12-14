import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/chart_transform.dart';
import '../core/storage.dart';
import '../core/song_reading.dart';
import '../core/song_search.dart';
import '../core/theory.dart';
import 'screens.dart';
import 'state.dart';
import 'transpose/session.dart';
import 'transpose/song_sheet.dart';

// Original lyrics authored for this application; never an imported catalogue.
const demoSongs = [
  (
    id: 'demo-dawn',
    title: 'Lumina dimineții',
    text:
        '[C]Vine ziua [G]peste deal,\n[Am]Pașii mei duc [F]dorul clar.\n[C]Cânt un drum [G]spre început,\n[F]Fiecare [G]pas e [C]cânt.',
  ),
  (
    id: 'demo-road',
    title: 'Un drum nou',
    text:
        '[C]Las o notă [Am]pe cărare,\n[F]Vântul o va [G]duce-n zare.\n[C]Strâng lumina [Am]într-un cânt,\n[F]Și pornesc cu [G]pasul [C]blând.',
  ),
];

// Only explicit anchors/lines or a wholly valid chord-only chart count.
bool _hasChords(String text, ChartLayout layout) {
  final tokens = layout == ChartLayout.inline
      ? text.contains('[')
            ? RegExp(r'\[([^\[\]]+)\]').allMatches(text).map((m) => m[1]!)
            : text.split(RegExp(r'[\s|]+')).where((s) => s.isNotEmpty)
      : text
            .split('\n')
            .indexed
            .where((line) => line.$1.isEven)
            .expand((line) => line.$2.split(RegExp(r'[\s|]+')));
  var found = false;
  for (final token in tokens) {
    if (token == 'N.C.') continue;
    try {
      ChordSymbol.parse(token);
      found = true;
    } on FormatException {
      if (layout == ChartLayout.inline && !text.contains('[')) return false;
    }
  }
  return found;
}

class SongsScreen extends ConsumerStatefulWidget {
  const SongsScreen({super.key});
  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  String query = '', filter = 'Toate';
  final favorites = <String>{};
  bool savingFavorite = false, opening = false;

  Future<bool> favorite(String id) async {
    if (savingFavorite) return favorites.contains(id);
    final next = {...favorites};
    next.contains(id) ? next.remove(id) : next.add(id);
    setState(() => savingFavorite = true);
    try {
      final saved = await ref
          .read(storeProvider)
          .preferences
          .setStringList('musicmind.songFavorites', next.toList());
      if (!saved) throw StateError('Favorite save failed');
      if (mounted) {
        setState(() {
          favorites.clear();
          favorites.addAll(next);
        });
      }
      return next.contains(id);
    } catch (_) {
      try {
        await ref.read(storeProvider).preferences.reload();
      } catch (_) {
        // Keep the original failure visible; do not publish the failed edit.
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save favorite. Try again.')),
        );
      }
      return favorites.contains(id);
    } finally {
      if (mounted) setState(() => savingFavorite = false);
    }
  }

  @override
  void initState() {
    super.initState();
    favorites.addAll(
      ref
              .read(storeProvider)
              .preferences
              .getStringList('musicmind.songFavorites') ??
          [],
    );
  }

  Future<void> openSong({
    required String id,
    required String title,
    required String text,
    required ChartOptions options,
    MusicProject? project,
  }) async {
    if (opening) return;
    opening = true;
    final openedAt = DateTime.now().toUtc();
    // Navigate before writing preferences: a slow write must never open a
    // reader later over a page the user has since chosen.
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SongDetail(
              songId: id,
              title: title,
              text: text,
              options: options,
              isDemo: project == null,
              favorite: favorites.contains(id),
              onFavorite: () => favorite(id),
              onEdit: project == null
                  ? null
                  : () {
                      final saved = ref
                          .read(projectsProvider)
                          .where((p) => p.id == project.id)
                          .firstOrNull;
                      if (saved == null) return;
                      ref
                          .read(transposeSessionProvider.notifier)
                          .switchProject(saved);
                      context.push('/transpose');
                    },
            ),
          ),
        )
        .whenComplete(() => opening = false);
    try {
      await ref.read(songReadingsProvider.notifier).opened(id, at: openedAt);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save opening history. You can still read the song.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final readingState = ref.watch(songReadingsProvider);
    final readings = readingState.asData?.value ?? <String, SongReading>{};
    final projects =
        ref.watch(projectsProvider).where((p) => p.chart != null).toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    bool visible(String id, String title, String text, ChartLayout layout) =>
        matchesSongQuery(
          query: query,
          title: title,
          text: text,
          layout: layout,
        ) &&
        (filter != 'Favorite' || favorites.contains(id)) &&
        (filter != 'Recente' || readings.containsKey(id)) &&
        (filter != 'Cu acorduri' || _hasChords(text, layout));
    String keyLabel(String id, ChartOptions saved) {
      final options = songReadingOptions(saved, readings[id]?.tonic);
      return '${options.targetConcert.tonic}${options.mode == KeyMode.minor ? 'm' : ''}';
    }

    final rows = <({String id, Widget row})>[
      for (final p in projects)
        if (visible(
          p.id,
          p.title,
          p.chart!.current.text,
          p.chart!.current.options.layout,
        ))
          (
            id: p.id,
            row: _SongRow(
              key: ValueKey('song-${p.id}'),
              title: p.title,
              subtitle: 'Local · versiuni salvate',
              musicalKey: keyLabel(p.id, p.chart!.current.options),
              favorite: favorites.contains(p.id),
              onOpen: () => openSong(
                id: p.id,
                title: p.title,
                text: p.chart!.current.text,
                options: p.chart!.current.options,
                project: p,
              ),
              onFavorite: savingFavorite ? null : () => favorite(p.id),
            ),
          ),
      for (final song in demoSongs)
        if (visible(song.id, song.title, song.text, ChartLayout.inline))
          (
            id: song.id,
            row: _SongRow(
              key: ValueKey('song-${song.id}'),
              title: song.title,
              subtitle: 'DEMO · versuri originale',
              musicalKey: keyLabel(song.id, const ChartOptions(target: 'C')),
              favorite: favorites.contains(song.id),
              onOpen: () => openSong(
                id: song.id,
                title: song.title,
                text: song.text,
                options: const ChartOptions(target: 'C'),
              ),
              onFavorite: savingFavorite ? null : () => favorite(song.id),
            ),
          ),
    ];
    if (filter == 'Recente') {
      rows.sort(
        (a, b) => readings[b.id]!.openedAt.compareTo(readings[a.id]!.openedAt),
      );
    }
    final entries = rows.map((entry) => entry.row).toList();
    return PageBody(
      title: 'Cântări',
      subtitle: 'Biblioteca ta de cântări',
      children: [
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: 'Caută o cântare...',
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(32),
              borderSide: BorderSide(
                color: colors.primary.withValues(alpha: .4),
              ),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(32)),
          ),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final value in [
                'Toate',
                'Favorite',
                'Cu acorduri',
                'Recente',
              ])
                Padding(
                  padding: EdgeInsets.only(right: value == 'Recente' ? 0 : 8),
                  child: ChoiceChip(
                    label: Text(value),
                    labelStyle: const TextStyle(fontSize: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                    selected: filter == value,
                    onSelected: (_) => setState(() => filter = value),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final heading = Text(
              filter == 'Recente' ? 'Deschise recent' : 'Biblioteca ta',
              style: Theme.of(context).textTheme.titleSmall,
            );
            final add = TextButton.icon(
              onPressed: () => context.push('/transpose'),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Add / edit songs'),
            );
            // Preserve readable text and a full hit target at large font sizes.
            if (constraints.maxWidth < 320 ||
                MediaQuery.textScalerOf(context).scale(14) > 18) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: add),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: heading),
                add,
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        if (readingState.hasError)
          const Text(
            'Preferințele de lectură nu pot fi citite. Datele existente au fost păstrate.',
          ),
        if (entries.isNotEmpty)
          Column(
            children: [
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: entry,
                ),
            ],
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              filter == 'Recente'
                  ? 'Nicio cântare deschisă încă. Deschide o cântare pentru a o găsi aici.'
                  : 'Nicio cântare găsită. Încearcă altă căutare sau adaugă o cântare.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          filter == 'Recente'
              ? 'Cântările de pe acest dispozitiv, în ordinea ultimei deschideri.'
              : 'Demo-uri cu versuri originale. Cântările și favoritele rămân pe acest dispozitiv.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.musicalKey,
    required this.favorite,
    required this.onOpen,
    required this.onFavorite,
  });
  final String title, subtitle, musicalKey;
  final bool favorite;
  final VoidCallback onOpen;
  final VoidCallback? onFavorite;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: colors.outline.withValues(alpha: .65)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.surfaceContainerLow, colors.surface],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 16, right: 8),
          minVerticalPadding: 14,
          leading: Container(
            width: 48,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primary.withValues(alpha: .25),
                  colors.primary.withValues(alpha: .06),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.music_note_rounded,
              size: 30,
              color: colors.primary,
            ),
          ),
          title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          titleTextStyle: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          subtitle: Text('$subtitle · $musicalKey'),
          subtitleTextStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.6,
          ),
          onTap: onOpen,
          trailing: IconButton(
            tooltip: favorite ? 'Remove favorite' : 'Add favorite',
            onPressed: onFavorite,
            color: favorite ? colors.primary : colors.onSurfaceVariant,
            icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
          ),
        ),
      ),
    );
  }
}

class SongDetail extends ConsumerStatefulWidget {
  const SongDetail({
    super.key,
    required this.title,
    required this.text,
    this.songId,
    this.options = const ChartOptions(target: 'C'),
    this.isDemo = true,
    this.favorite = false,
    this.onFavorite,
    this.onEdit,
  });
  final String title, text;
  final String? songId;
  final ChartOptions options;
  final bool favorite, isDemo;
  final Future<bool> Function()? onFavorite;
  final VoidCallback? onEdit;
  @override
  ConsumerState<SongDetail> createState() => _SongDetailState();
}

// Existing preview callers keep their public constructor.
typedef DemoSongDetail = SongDetail;

class _SongDetailState extends ConsumerState<SongDetail> {
  static const majorKeys = [
    'C',
    'Db',
    'D',
    'Eb',
    'E',
    'F',
    'Gb',
    'G',
    'Ab',
    'A',
    'Bb',
    'B',
  ];
  static const minorKeys = [
    'C',
    'C#',
    'D',
    'Eb',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'Bb',
    'B',
  ];
  List<String> get keys =>
      widget.options.mode == KeyMode.minor ? minorKeys : majorKeys;
  late String target;
  int selectionAttempt = 0;
  String? problem;
  bool chords = true, savingFavorite = false, savingKey = false;
  late bool favorite = widget.favorite;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(songReadingsProvider).asData?.value[widget.songId];
    target = songReadingOptions(
      widget.options,
      saved?.tonic,
    ).targetConcert.tonic.toString();
  }

  Future<void> changeKey(String value) async {
    if (savingKey) return;
    setState(() {
      savingKey = true;
      selectionAttempt++;
      problem = null;
    });
    try {
      // Validate spelling and the whole chart before committing the selection.
      songReadingOptions(widget.options, value).transform(widget.text);
      if (widget.songId != null) {
        await ref
            .read(songReadingsProvider.notifier)
            .selectKey(widget.songId!, value);
      }
      if (mounted) setState(() => target = value);
    } catch (error) {
      if (mounted) {
        setState(
          () => problem = error is FormatException
              ? error.message
              : 'Could not save this key. Your previous key was kept. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => savingKey = false);
    }
  }

  void stepKey(int semitones) =>
      changeKey(keys[(SpelledNote.parse(target).pitchClass + semitones) % 12]);

  Future<void> toggleFavorite() async {
    setState(() => savingFavorite = true);
    final next = await widget.onFavorite!();
    if (mounted) {
      setState(() {
        favorite = next;
        savingFavorite = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = songReadingOptions(widget.options, target);
    String? rendered, renderError;
    try {
      rendered = options.transform(widget.text);
    } on FormatException catch (error) {
      renderError = error.message;
    }
    final availableKeys = {...keys, target}.toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cântare'),
        actions: [
          if (widget.onEdit != null)
            IconButton(
              tooltip: 'Edit song',
              onPressed: () {
                Navigator.of(context).pop();
                widget.onEdit!();
              },
              icon: const Icon(Icons.edit_outlined),
            ),
          if (widget.onFavorite != null)
            IconButton(
              tooltip: favorite ? 'Remove favorite' : 'Add favorite',
              onPressed: savingFavorite ? null : toggleFavorite,
              icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
            ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          title: widget.title,
          subtitle: widget.isDemo
              ? 'DEMO · versuri originale'
              : 'Cântare locală · lectură și transpunere',
          children: [
            Text(
              'Tonalitate originală: ${widget.options.sourceConcert.tonic} ${widget.options.mode.name}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: 'Transpose −',
                  onPressed: savingKey ? null : () => stepKey(-1),
                  icon: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: target,
                    // FormField owns a temporary value; discard it after every
                    // attempted change so a failed write shows the saved key.
                    key: ValueKey('$target:$selectionAttempt'),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tonalitate curentă',
                    ),
                    items: [
                      for (final key in availableKeys)
                        DropdownMenuItem(
                          value: key,
                          child: Text(
                            '$key${options.mode == KeyMode.minor ? 'm' : ''}',
                          ),
                        ),
                    ],
                    onChanged: savingKey ? null : (value) => changeKey(value!),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Transpose +',
                  onPressed: savingKey ? null : () => stepKey(1),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (savingKey) const LinearProgressIndicator(),
            if (problem != null || renderError != null)
              Semantics(liveRegion: true, child: Text(problem ?? renderError!)),
            if (widget.options.output == PitchConvention.written ||
                widget.options.input == PitchConvention.written)
              Text(
                'Tonalitatea selectată este de concert. Afișare: ${options.output.name}; ${options.instrument.label}.',
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show chords'),
              value: chords,
              onChanged: (value) => setState(() => chords = value),
            ),
            if (rendered != null)
              SongSheet(
                title: widget.title,
                text: rendered,
                layout: options.layout,
                showChords: chords,
              ),
          ],
        ),
      ),
    );
  }
}
