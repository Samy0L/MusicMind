import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/photo_chart.dart';
import 'package:musicmind/core/photo_import.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/transpose/add_song_dialog.dart';
import 'package:musicmind/features/transpose/screen.dart';

// Synthetic OCR geometry, not evidence of camera or recognition accuracy.
PhotoScan fixture() => PhotoScan(
  bytes: base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a9S8AAAAASUVORK5CYII=',
  ),
  rawText: 'C G/B\nMorning light',
  engine: 'synthetic test fixture',
  words: const [
    PhotoWord('C', 10, 10, 10, 10),
    PhotoWord('G/B', 90, 10, 20, 10),
    PhotoWord('Morning', 10, 30, 70, 10),
    PhotoWord('light', 90, 30, 50, 10),
  ],
);

class FakePhotos implements PhotoImporter {
  Future<PhotoScan?> Function(bool)? onPick;
  final saved = <String, Uint8List>{};
  final sources = <bool>[];
  bool failRetain = false;
  @override
  Future<PhotoScan?> pick({required bool camera}) async {
    sources.add(camera);
    return onPick == null ? fixture() : onPick!(camera);
  }

  @override
  Future<PhotoScan?> recover() async => null;
  @override
  Future<void> retain(String id, Uint8List bytes) async {
    if (failRetain) throw StateError('Photo storage unavailable');
    saved[id] = bytes;
  }

  @override
  Future<Uint8List?> load(String id) async => saved[id];
  @override
  Future<void> remove(String id) async {
    saved.remove(id);
  }
}

void main() {
  test(
    'original photo survives duplication and is removed after its final project',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final photos = FakePhotos();
      final container = ProviderContainer(
        overrides: [
          storeProvider.overrideWithValue(store),
          photoImporterProvider.overrideWithValue(photos),
        ],
      );
      addTearDown(container.dispose);
      final source = PhotoSource(
        id: 'original-photo',
        rawText: fixture().rawText,
        engine: fixture().engine,
      );
      final original = store.create('Original', '', photoSource: source);
      final copy = store.create('Copy', '', photoSource: source);
      final projects = container.read(projectsProvider.notifier);
      await photos.retain(source.id, fixture().bytes);
      await projects.save(original);
      await projects.save(copy);
      expect(store.readProjects().first.photoSource!.rawText, source.rawText);
      await projects.remove(original.id);
      expect(photos.saved, contains(source.id));
      await projects.remove(copy.id);
      expect(photos.saved, isEmpty);
    },
  );
  testWidgets('photo storage failure retains a retryable creation draft', (
    tester,
  ) async {
    final photos = FakePhotos()..failRetain = true;
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          photoImporterProvider.overrideWithValue(photos),
        ],
        child: const MaterialApp(home: Scaffold(body: TransposeScreen())),
      ),
    );
    await tester.tap(find.text('Add song'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, 'Retry me');
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create song'));
    await tester.pumpAndSettle();
    expect(store.readProjects(), isEmpty);
    expect(photos.saved, isEmpty);
    await tester.ensureVisible(find.text('Add song'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add song'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.first).controller!.text, 'Retry me');
    expect(
      tester.widget<TextField>(fields.last).controller!.text,
      fixture().chart,
    );
    photos.failRetain = false;
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create song'));
    await tester.pumpAndSettle();
    expect(store.readProjects().single.title, 'Retry me');
  });
  test('OCR geometry anchors slash chords without changing lyric words', () {
    expect(fixture().chart, '[C]Morning [G/B]light');
    expect(
      const ChartOptions(target: 'D').transform(fixture().chart),
      '[D]Morning [A/C#]light',
    );
    expect(
      photoWordsToChart(const [PhotoWord('Unreadab1e', 1, 1, 50, 10)]),
      'Unreadab1e',
    );
    expect(
      () => photoWordsToChart(const [PhotoWord('C', double.nan, 1, 1, 1)]),
      throwsFormatException,
    );
    expect(
      () => PhotoSource.fromJson({
        'id': '../escape',
        'rawText': '',
        'engine': '',
      }),
      throwsFormatException,
    );
  });
  testWidgets(
    'gallery OCR is reviewed, corrected and saved with immutable source',
    (tester) async {
      final photos = FakePhotos();
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(store),
            photoImporterProvider.overrideWithValue(photos),
          ],
          child: const MaterialApp(home: Scaffold(body: TransposeScreen())),
        ),
      );
      await tester.tap(find.text('Add song'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'Photo song');
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(photos.sources, [false]);
      expect(
        tester.widget<TextField>(fields.last).controller!.text,
        '[C]Morning [G/B]light',
      );
      await tester.ensureVisible(find.text('Create song'));
      await tester.tap(find.text('Create song'));
      await tester.pumpAndSettle();
      expect(store.readProjects(), isEmpty);
      await tester.enterText(fields.last, '[Cmaj7]Morning [G/B]light');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create song'));
      await tester.pumpAndSettle();
      final project = store.readProjects().single;
      expect(project.chart!.current.text, '[Cmaj7]Morning [G/B]light');
      expect(project.photoSource!.rawText, fixture().rawText);
      expect(photos.saved[project.photoSource!.id], fixture().bytes);
      expect(
        project.copyWith(title: 'Rename').photoSource!.id,
        project.photoSource!.id,
      );
      expect(find.text('Original photo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'camera cancel and failure preserve typed text; late OCR is ignored after closing',
    (tester) async {
      final photos = FakePhotos()..onPick = (_) async => null;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<NewSong>(
                  context: context,
                  builder: (_) => AddSongDialog(importer: photos),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.last, '[Am]Keep my draft');
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
      expect(photos.sources, [true]);
      expect(
        tester.widget<TextField>(fields.last).controller!.text,
        '[Am]Keep my draft',
      );
      photos.onPick = (_) async =>
          throw const FormatException('Camera unavailable');
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
      expect(find.text('Camera unavailable'), findsOneWidget);
      final pending = Completer<PhotoScan?>();
      photos.onPick = (_) => pending.future;
      await tester.tap(find.text('Take photo'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      pending.complete(fixture());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
