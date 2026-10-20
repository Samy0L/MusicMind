// Widget render using real OCR from an authored synthetic image; not device QA.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/design.dart';
import 'package:musicmind/core/photo_chart.dart';
import 'package:musicmind/core/photo_import_native.dart';
import 'package:musicmind/features/transpose/add_song_dialog.dart';

void main() {
  for (final width in [320.0, 1440.0]) {
    testWidgets('photo review preview $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      late PhotoScan scan;
      await tester.runAsync(() async {
        for (final font in {
          'Roboto': 'C:/Windows/Fonts/segoeui.ttf',
          'monospace': 'C:/Windows/Fonts/consola.ttf',
          'MaterialIcons':
              '../.tooling/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
        }.entries) {
          final bytes = await File(font.value).readAsBytes();
          await (FontLoader(
            font.key,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        }
        final json =
            jsonDecode(
                  await File(
                    '../.tooling/photo-ocr-validation/result.json',
                  ).readAsString(),
                )
                as Map<String, dynamic>;
        scan = PhotoScan(
          bytes: await File('tool/fixtures/song_photo.png').readAsBytes(),
          rawText: json['text'] as String,
          engine: 'Tesseract.js 6.0.1 synthetic print fixture',
          words: [
            for (final word in json['words'] as List)
              PhotoWord.fromJson(word as Map<String, dynamic>),
          ],
        );
      });
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            theme: Design.theme(Brightness.dark),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<NewSong>(
                    context: context,
                    builder: (_) => AddSongDialog(
                      importer: NativePhotoImporter(),
                      recovered: scan,
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(scan.bytes),
          tester.element(find.byType(AddSongDialog)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory('../.tooling/photo-ocr-validation');
        await dir.create(recursive: true);
        await File(
          '${dir.path}/review-${width.toInt()}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    });
  }
}
