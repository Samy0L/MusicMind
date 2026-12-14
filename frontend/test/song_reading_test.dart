import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/chart_history.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/song_reading.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/core/theory.dart';
import 'package:musicmind/features/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Like SharedPreferences legacy, update the cache before awaiting persistence.
// A failed platform write must not appear saved to a newly created provider.
class ControlledPreferences implements SharedPreferences {
  final disk = <String, String>{};
  final cache = <String, String>{};
  bool failNext = false;
  bool throwNext = false;

  @override
  String? getString(String key) => cache[key];

  @override
  Future<bool> setString(String key, String value) async {
    cache[key] = value;
    if (throwNext) {
      throwNext = false;
      throw StateError('Storage write threw');
    }
    if (failNext) {
      failNext = false;
      return false;
    }
    disk[key] = value;
    return true;
  }

  @override
  Future<void> reload() async {
    cache
      ..clear()
      ..addAll(disk);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer songContainer(LocalStore store) {
  final container = ProviderContainer(
    overrides: [storeProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  late LocalStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = LocalStore(await SharedPreferences.getInstance());
  });

  test(
    'legacy empty preferences need no migration and retain favorites',
    () async {
      await store.preferences.setStringList('musicmind.songFavorites', [
        'demo-road',
      ]);
      final container = songContainer(store);
      expect(container.read(songReadingsProvider).requireValue, isEmpty);
      expect(store.preferences.getString(SongReadingStore.key), isNull);
      expect(store.preferences.getStringList('musicmind.songFavorites'), [
        'demo-road',
      ]);
      expect(store.readProjects(), isEmpty);
    },
  );

  test(
    'opening and selected key survive fresh provider and UTC reload',
    () async {
      final opened = DateTime.parse('2026-11-16T10:02:03+02:00');
      final first = songContainer(store);
      await first
          .read(songReadingsProvider.notifier)
          .opened('local-one', at: opened);
      await first
          .read(songReadingsProvider.notifier)
          .selectKey('local-one', 'Eb');
      final reloaded = songContainer(
        LocalStore(await SharedPreferences.getInstance()),
      );
      final reading = reloaded
          .read(songReadingsProvider)
          .requireValue['local-one']!;
      expect(reading.tonic, 'Eb');
      expect(reading.openedAt, opened.toUtc());
      expect(reading.openedAt.isUtc, isTrue);
      expect(
        SongReadingStore(store.preferences).read()['local-one']!.toJson(),
        reading.toJson(),
      );
    },
  );

  test(
    'queued opens and key writes retain independent songs and recency',
    () async {
      final container = songContainer(store);
      final songs = container.read(songReadingsProvider.notifier);
      final first = DateTime.utc(2026, 11, 15);
      final second = DateTime.utc(2026, 11, 16);
      await Future.wait([
        songs.opened('one', at: first),
        songs.selectKey('one', 'Bb'),
        songs.opened('two', at: second),
        songs.selectKey('two', 'F#'),
      ]);
      var data = container.read(songReadingsProvider).requireValue;
      expect(data.keys, unorderedEquals(['one', 'two']));
      expect(data['one']!.tonic, 'Bb');
      expect(data['one']!.openedAt, first);
      expect(data['two']!.tonic, 'F#');
      expect(data['two']!.openedAt, second);
      await songs.opened('one', at: second.add(const Duration(minutes: 1)));
      data = container.read(songReadingsProvider).requireValue;
      expect(data['one']!.tonic, 'Bb');
      expect(data['one']!.openedAt.isAfter(data['two']!.openedAt), isTrue);
      expect(() => data.clear(), throwsUnsupportedError);
    },
  );

  test(
    'reading never changes authored text, revision, or modification time',
    () async {
      final project = store.create(
        'Cântare originală',
        'Versuri și acorduri',
        chart: ChartHistory.first(
          '[C]Pașii [G/B]mei',
          const ChartOptions(target: 'D'),
        ),
      );
      await store.writeProjects([project]);
      final original = store.preferences.getString(LocalStore.projectsKey);
      final container = songContainer(store);
      await container.read(songReadingsProvider.notifier).opened(project.id);
      await container
          .read(songReadingsProvider.notifier)
          .selectKey(project.id, 'Ab');
      expect(store.preferences.getString(LocalStore.projectsKey), original);
      expect(store.readProjects().single.toJson(), project.toJson());
      expect(container.read(projectsProvider).single.chart!.generation, 1);
    },
  );

  test('corrupt reading data is reported and is never overwritten', () async {
    const raw = '{broken reader data';
    await store.preferences.setString(SongReadingStore.key, raw);
    expect(SongReadingStore(store.preferences).read, throwsFormatException);
    final container = songContainer(store);
    expect(container.read(songReadingsProvider).hasError, isTrue);
    await expectLater(
      container.read(songReadingsProvider.notifier).opened('one'),
      throwsA(anything),
    );
    await expectLater(
      container.read(songReadingsProvider.notifier).selectKey('one', 'D'),
      throwsA(anything),
    );
    expect(store.preferences.getString(SongReadingStore.key), raw);
  });

  for (final failure in ['false', 'exception']) {
    test(
      'a $failure write retains published and reloaded state and can retry',
      () async {
        final preferences = ControlledPreferences();
        final controlled = LocalStore(preferences);
        final container = songContainer(controlled);
        final songs = container.read(songReadingsProvider.notifier);
        await songs.opened('one', at: DateTime.utc(2026, 11, 15));
        await songs.selectKey('one', 'D');
        final original = preferences.disk[SongReadingStore.key];
        preferences.failNext = failure == 'false';
        preferences.throwNext = failure == 'exception';
        await expectLater(songs.selectKey('one', 'F#'), throwsStateError);
        expect(
          container.read(songReadingsProvider).requireValue['one']!.tonic,
          'D',
        );
        expect(preferences.disk[SongReadingStore.key], original);
        final reloaded = songContainer(controlled);
        expect(
          reloaded.read(songReadingsProvider).requireValue['one']!.tonic,
          'D',
        );
        await songs.selectKey('one', 'F#');
        expect(
          container.read(songReadingsProvider).requireValue['one']!.tonic,
          'F#',
        );
        expect(SongReadingStore(preferences).read()['one']!.tonic, 'F#');
      },
    );
  }

  test(
    'invalid keys and oversized preference sets fail without mutation',
    () async {
      final container = songContainer(store);
      final songs = container.read(songReadingsProvider.notifier);
      await songs.opened('one');
      final raw = store.preferences.getString(SongReadingStore.key);
      expect(() => songs.selectKey('one', 'H'), throwsFormatException);
      await expectLater(
        SongReadingStore(store.preferences).write({
          for (var i = 0; i <= SongReadingStore.maxEntries; i++)
            '$i': SongReading(openedAt: DateTime.utc(2026)),
        }),
        throwsFormatException,
      );
      expect(store.preferences.getString(SongReadingStore.key), raw);
    },
  );

  test('saved offsets are resolved once and selected tonic replaces them', () {
    const saved = ChartOptions(
      target: 'D',
      semitones: 1,
      flats: true,
      notation: ChartNotation.roman,
    );
    const text = '[Cmaj7/E]Bună [G7/B]ziua';
    expect(
      songReadingOptions(saved, null).transform(text),
      '[Ebmaj7/G]Bună [Bb7/D]ziua',
    );
    expect(
      songReadingOptions(saved, 'F').transform(text),
      '[Fmaj7/A]Bună [C7/E]ziua',
    );
    expect(saved.transform(text), '[Imaj7/III]Bună [V7/VII]ziua');
  });

  test(
    'reader retains explicit written and concert instrument conventions',
    () {
      const written = ChartOptions(
        target: 'D',
        semitones: 1,
        flats: true,
        instrument: TransposingInstrument.bFlat,
        input: PitchConvention.written,
        output: PitchConvention.written,
      );
      const text = '[Dmaj7/F#]Cântă [A7/C#]iar';
      expect(
        songReadingOptions(written, null).transform(text),
        '[Fmaj7/A]Cântă [C7/E]iar',
      );
      expect(
        songReadingOptions(written, 'D').transform(text),
        '[Emaj7/G#]Cântă [B7/D#]iar',
      );
      final concert = written.copyWith(output: PitchConvention.concert);
      expect(
        songReadingOptions(concert, 'D').transform(text),
        '[Dmaj7/F#]Cântă [A7/C#]iar',
      );
    },
  );

  for (final mode in KeyMode.values) {
    test(
      '${mode.name} reader transposes roots and slash bass across all twelve keys',
      () {
        const targets = [
          'C',
          'Db',
          'D',
          'Eb',
          'E',
          'F',
          'F#',
          'G',
          'Ab',
          'A',
          'Bb',
          'B',
        ];
        final source = mode == KeyMode.major ? 'C' : 'A';
        final saved = ChartOptions(source: source, target: source, mode: mode);
        const text =
            'Strofă\r\n[Cmaj7/E]Lumi[Gsus4/B]nă\r\n[Fdim7]Pașii [Gaug]mei [Am9]se [G7(b9)/B]întorc.';
        final pattern = RegExp(r'\[([^\]]+)\]');
        final originals = pattern
            .allMatches(text)
            .map((m) => ChordSymbol.parse(m[1]!))
            .toList();
        for (final target in targets) {
          final result = songReadingOptions(saved, target).transform(text);
          final transformed = pattern
              .allMatches(result)
              .map((m) => ChordSymbol.parse(m[1]!))
              .toList();
          final shift =
              (SpelledNote.parse(target).pitchClass -
                  SpelledNote.parse(source).pitchClass) %
              12;
          expect(
            result.replaceAll(pattern, ''),
            text.replaceAll(pattern, ''),
            reason: target,
          );
          expect(transformed, hasLength(originals.length));
          for (var i = 0; i < originals.length; i++) {
            expect(
              transformed[i].root.pitchClass,
              (originals[i].root.pitchClass + shift) % 12,
              reason: '$target chord $i',
            );
            expect(
              transformed[i].suffix,
              originals[i].suffix,
              reason: '$target suffix $i',
            );
            if (originals[i].bass != null) {
              expect(
                transformed[i].bass!.pitchClass,
                (originals[i].bass!.pitchClass + shift) % 12,
                reason: '$target bass $i',
              );
            }
          }
          final back = ChartOptions(
            source: target,
            target: source,
            mode: mode,
          ).transform(result);
          expect(back, text, reason: '$target round trip');
        }
      },
    );
  }

  test('reader preserves alternating chord and lyric layout', () {
    const saved = ChartOptions(target: 'C', layout: ChartLayout.chordLines);
    final reader = songReadingOptions(saved, 'D');
    expect(reader.layout, ChartLayout.chordLines);
    expect(
      reader.transform('Cmaj7     G/B\nCântă     iar'),
      'Dmaj7     A/C#\nCântă     iar',
    );
    expect(saved.toJson()['target'], 'C');
  });

  test('reading schema and tonic are validated before use', () async {
    for (final value in [
      {'schema': 99, 'songs': <String, dynamic>{}},
      {
        'schema': 1,
        'songs': {
          'one': {'openedAt': 'wrong'},
        },
      },
      {
        'schema': 1,
        'songs': {
          'one': {'openedAt': '2026-11-16T00:00:00Z', 'tonic': 'H'},
        },
      },
    ]) {
      final raw = jsonEncode(value);
      await store.preferences.setString(SongReadingStore.key, raw);
      expect(SongReadingStore(store.preferences).read, throwsFormatException);
      expect(store.preferences.getString(SongReadingStore.key), raw);
    }
  });
}
