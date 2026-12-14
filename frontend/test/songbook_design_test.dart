import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/chart_history.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/design.dart';
import 'package:musicmind/core/song_reading.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/core/theory.dart';
import 'package:musicmind/features/songs.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/transpose/session.dart';
import 'package:musicmind/features/transpose/song_sheet.dart';
import 'package:musicmind/features/transpose/screen.dart';
import 'package:musicmind/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Model the legacy plugin's eager cache so rollback is tested across reloads.
class FailingReadingPreferences implements SharedPreferences {
  final disk = <String, String>{}, cache = <String, String>{};
  bool failNext = false;
  Completer<void>? holdNext;
  @override
  String? getString(String key) => cache[key];
  @override
  List<String>? getStringList(String key) => [];
  @override
  Future<bool> setString(String key, String value) async {
    cache[key] = value;
    final gate = holdNext;
    holdNext = null;
    if (gate != null) await gate.future;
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

Future<LocalStore> songStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore(await SharedPreferences.getInstance());
  MusicProject song(String id, String text, int day, {ChartLayout? layout}) =>
      MusicProject(
        id: id,
        title: id,
        description: '',
        createdAt: DateTime.utc(2026, 11, 1),
        updatedAt: DateTime.utc(2026, 11, day),
        chart: ChartHistory.first(
          text,
          ChartOptions(
            source: 'C',
            target: 'C',
            layout:
                layout ??
                (text.contains('[')
                    ? ChartLayout.inline
                    : ChartLayout.chordLines),
          ),
        ),
      );
  await store.writeProjects([
    song('Older chords', '[Cmaj7]Original [G/B]words', 1),
    song(
      'Newest lyrics',
      '\nThese lyrics contain a word A but no chord anchors.',
      3,
    ),
    song('Middle chords', '[Am7]Another [F]song', 2),
    song(
      'Chord-only symbols',
      'Cmaj7 G/B Am7 | F',
      4,
      layout: ChartLayout.inline,
    ),
  ]);
  return store;
}

Future<void> showSongs(WidgetTester tester, LocalStore store) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: MaterialApp(
        theme: Design.theme(Brightness.dark),
        home: const Scaffold(body: SafeArea(child: SongsScreen())),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chord filter uses anchors and recents use opening timestamps', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await songStore();
    await SongReadingStore(store.preferences).write({
      'Older chords': SongReading(openedAt: DateTime.utc(2026, 11, 10)),
      'Middle chords': SongReading(openedAt: DateTime.utc(2026, 11, 8)),
      'demo-dawn': SongReading(openedAt: DateTime.utc(2026, 11, 9)),
    });
    await showSongs(tester, store);
    expect(find.text('Caută o cântare...'), findsOneWidget);
    await tester.tap(find.text('Cu acorduri'));
    await tester.pumpAndSettle();
    expect(find.text('Older chords'), findsOneWidget);
    expect(find.text('Middle chords'), findsOneWidget);
    expect(find.text('Chord-only symbols'), findsOneWidget);
    expect(find.text('Newest lyrics'), findsNothing);
    await tester.ensureVisible(find.text('Recente'));
    await tester.tap(find.text('Recente'));
    await tester.pumpAndSettle();
    expect(find.text('Newest lyrics'), findsNothing);
    expect(find.text('Chord-only symbols'), findsNothing);
    expect(find.text('Un drum nou'), findsNothing);
    expect(find.text('Lumina dimineții'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Older chords')).dy,
      lessThan(tester.getTopLeft(find.text('Lumina dimineții')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Lumina dimineții')).dy,
      lessThan(tester.getTopLeft(find.text('Middle chords')).dy),
    );
    expect(find.text('Deschise recent'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite filter and demo-detail changes persist together', (
    tester,
  ) async {
    final store = await songStore();
    await showSongs(tester, store);
    await tester.enterText(find.byType(TextField), 'nou');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add favorite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();
    expect(find.text('Un drum nou'), findsOneWidget);
    expect(store.preferences.getStringList('musicmind.songFavorites'), [
      'demo-road',
    ]);
    await tester.tap(find.text('Un drum nou'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Transpose +'));
    await tester.pumpAndSettle();
    expect(find.text('Db'), findsOneWidget);
    expect(find.textContaining('Bbm'), findsWidgets);
    expect(find.text('Tonalitate originală: C major'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove favorite'));
    await tester.pumpAndSettle();
    expect(store.preferences.getStringList('musicmind.songFavorites'), isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Un drum nou'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('library searches Romanian title and anchored lyric syllables', (
    tester,
  ) async {
    final store = await songStore();
    final local = store.create(
      'Cântarea zorilor',
      '',
      chart: ChartHistory.first(
        '[Cmaj7]Lu[G/B]mina strălucește.\n[Am7]Pașii spre înălțimi.',
        const ChartOptions(target: 'C'),
      ),
    );
    await store.writeProjects([local, ...store.readProjects()]);
    await showSongs(tester, store);
    for (final query in [
      'CANTAREA ZORILOR',
      'lumina straluceste',
      'zorilor inaltimi',
      'paşii',
      'pa\u0306s\u0326ii',
      'i\u0302na\u0306lt\u0326imi',
    ]) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(find.text('Cântarea zorilor'), findsOneWidget, reason: query);
    }
    for (final query in ['maj7', 'g/b', 'zorilor absent']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      expect(find.text('Cântarea zorilor'), findsNothing, reason: query);
    }
    expect(
      local.chart!.current.text,
      '[Cmaj7]Lu[G/B]mina strălucește.\n[Am7]Pașii spre înălțimi.',
    );
    expect(tester.takeException(), isNull);
  });

  for (final mode in KeyMode.values) {
    testWidgets(
      'local ${mode.name} reader persists key without changing song revisions',
      (tester) async {
        final store = await songStore();
        final minor = mode == KeyMode.minor;
        final original = minor ? 'A' : 'C';
        final target = minor ? 'B' : 'D';
        final text = minor
            ? 'Strofa 1\n[Am]Pașii [E7/G#]mei\nRefren\n[Dm9]Spre [E7(b9)]zări\nBridge\n[Fmaj7]Un nou [Am]cânt.'
            : 'Strofa 1\n[Cmaj7]Pașii [G/B]mei\nRefren\n[Dm9]Spre [G7(b9)]zări\nBridge\n[Fadd9]Un nou [C6/9/E]cânt.';
        final options = ChartOptions(
          source: original,
          target: original,
          mode: mode,
        );
        final song = store.create(
          'Cântare ${mode.name}',
          '',
          chart: ChartHistory.first(text, options),
        );
        await store.writeProjects([song]);
        final projectSnapshot = store.preferences.getString(
          LocalStore.projectsKey,
        );
        await showSongs(tester, store);
        await tester.tap(
          find.descendant(
            of: find.byKey(ValueKey('song-${song.id}')),
            matching: find.byTooltip('Add favorite'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(song.title));
        await tester.pumpAndSettle();
        expect(find.byType(SongDetail), findsOneWidget);
        expect(
          find.text('Tonalitate originală: $original ${mode.name}'),
          findsOneWidget,
        );
        expect(tester.widget<SongSheet>(find.byType(SongSheet)).text, text);
        await tester.tap(find.byTooltip('Transpose +'));
        await tester.pumpAndSettle();
        final raised = minor ? 'Bb' : 'Db';
        expect(
          SongReadingStore(store.preferences).read()[song.id]!.tonic,
          raised,
        );
        expect(
          tester.widget<SongSheet>(find.byType(SongSheet)).text,
          options.copyWith(target: raised).transform(text),
        );
        await tester.tap(find.byTooltip('Transpose −'));
        await tester.pumpAndSettle();
        expect(tester.widget<SongSheet>(find.byType(SongSheet)).text, text);
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('$target${minor ? 'm' : ''}').last);
        await tester.pumpAndSettle();
        final rendered = options.copyWith(target: target).transform(text);
        expect(tester.widget<SongSheet>(find.byType(SongSheet)).text, rendered);
        expect(
          rendered.replaceAll(RegExp(r'\[[^\]]+\]'), ''),
          text.replaceAll(RegExp(r'\[[^\]]+\]'), ''),
        );
        expect(
          store.preferences.getString(LocalStore.projectsKey),
          projectSnapshot,
        );
        final openedAt = SongReadingStore(
          store.preferences,
        ).read()[song.id]!.openedAt;
        expect(
          openedAt.isBefore(
            DateTime.now().toUtc().add(const Duration(seconds: 1)),
          ),
          isTrue,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await showSongs(
          tester,
          LocalStore(await SharedPreferences.getInstance()),
        );
        await tester.tap(find.text('Favorite'));
        await tester.pumpAndSettle();
        expect(find.text(song.title), findsOneWidget);
        expect(find.byTooltip('Remove favorite'), findsOneWidget);
        expect(
          find.text('Local · versiuni salvate · $target${minor ? 'm' : ''}'),
          findsOneWidget,
        );
        await tester.tap(find.text('Recente'));
        await tester.pumpAndSettle();
        expect(find.text(song.title), findsOneWidget);
        await tester.tap(find.text(song.title));
        await tester.pumpAndSettle();
        expect(find.text('$target${minor ? 'm' : ''}'), findsOneWidget);
        expect(tester.widget<SongSheet>(find.byType(SongSheet)).text, rendered);
        expect(
          store.preferences.getString(LocalStore.projectsKey),
          projectSnapshot,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'failed dropdown write restores selected field, reading and persisted key',
    (tester) async {
      final preferences = FailingReadingPreferences();
      final store = LocalStore(preferences);
      final song = store.create(
        'Failure fixture',
        '',
        chart: ChartHistory.first(
          '[Cmaj7]Pașii [G/B]mei',
          const ChartOptions(target: 'C'),
        ),
      );
      await store.writeProjects([song]);
      final projectsSnapshot = preferences.getString(LocalStore.projectsKey);
      await showSongs(tester, store);
      await tester.tap(find.text(song.title));
      await tester.pumpAndSettle();
      final readingSnapshot = preferences.getString(SongReadingStore.key);
      final before = tester.widget<SongSheet>(find.byType(SongSheet)).text;
      preferences.failNext = true;
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('D').last);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Could not save this key. Your previous key was kept. Try again.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .state<FormFieldState<String>>(
              find.byType(DropdownButtonFormField<String>),
            )
            .value,
        'C',
      );
      expect(tester.widget<SongSheet>(find.byType(SongSheet)).text, before);
      expect(preferences.getString(SongReadingStore.key), readingSnapshot);
      expect(preferences.disk[SongReadingStore.key], readingSnapshot);
      expect(preferences.getString(LocalStore.projectsKey), projectsSnapshot);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'slow opening-history persistence does not delay or reopen reader',
    (tester) async {
      final preferences = FailingReadingPreferences();
      final store = LocalStore(preferences);
      final song = store.create(
        'Slow fixture',
        '',
        chart: ChartHistory.first(
          '[C]Lumina [G]vine',
          const ChartOptions(target: 'C'),
        ),
      );
      await store.writeProjects([song]);
      await showSongs(tester, store);
      final gate = Completer<void>();
      preferences.holdNext = gate;
      await tester.tap(find.text(song.title));
      await tester.pumpAndSettle();
      expect(gate.isCompleted, isFalse);
      expect(find.byType(SongDetail), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SongDetail), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SongDetail), findsNothing);
      expect(find.byType(SongsScreen), findsOneWidget);
      expect(SongReadingStore(preferences).read(), contains(song.id));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'read and key-save errors preserve corrupt preferences and source',
    (tester) async {
      final store = await songStore();
      await store.preferences.setString(SongReadingStore.key, '{broken');
      final projectSnapshot = store.preferences.getString(
        LocalStore.projectsKey,
      );
      await showSongs(tester, store);
      expect(
        find.text(
          'Preferințele de lectură nu pot fi citite. Datele existente au fost păstrate.',
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'Older');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Older chords'));
      await tester.pumpAndSettle();
      expect(find.byType(SongDetail), findsOneWidget);
      final before = tester.widget<SongSheet>(find.byType(SongSheet)).text;
      await tester.tap(find.byTooltip('Transpose +'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Could not save this key. Your previous key was kept. Try again.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<SongSheet>(find.byType(SongSheet)).text, before);
      expect(store.preferences.getString(SongReadingStore.key), '{broken');
      expect(
        store.preferences.getString(LocalStore.projectsKey),
        projectSnapshot,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reading a saved song and Edit retain existing unsaved editor draft',
    (tester) async {
      final store = await songStore();
      final song = store.readProjects().first;
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      final session = container.read(transposeSessionProvider.notifier);
      session.switchProject(song);
      session.edit(text: '[Cmaj7]Unsaved [G/B]editor words');
      router.go('/songs');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MusicMindApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(song.title));
      await tester.tap(find.text(song.title));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SongSheet>(find.byType(SongSheet)).text,
        song.chart!.current.text,
      );
      await tester.tap(find.byTooltip('Edit song'));
      await tester.pumpAndSettle();
      expect(find.byType(TransposeScreen), findsOneWidget);
      expect(find.text('Chord Transposer'), findsOneWidget);
      expect(
        container.read(transposeSessionProvider).text,
        '[Cmaj7]Unsaved [G/B]editor words',
      );
      expect(container.read(transposeSessionProvider).dirty, isTrue);
      expect(
        store.readProjects().first.chart!.current.text,
        song.chart!.current.text,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      router.go('/tuner');
    },
  );

  for (final width in [320.0, 360.0, 393.0, 430.0]) {
    testWidgets('songbook portrait layout at ${width.toInt()}dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      if (width == 320) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      await showSongs(tester, await songStore());
      expect(find.text('Toate'), findsOneWidget);
      expect(find.text('Cu acorduri'), findsOneWidget);
      await tester.ensureVisible(find.text('Recente'));
      expect(find.text('Recente').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
