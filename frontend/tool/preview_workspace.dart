// Run: flutter test tool/preview_workspace.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/core/chart_history.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/theory.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/tuner/capture_contract.dart';
import 'package:musicmind/features/tuner/controller.dart';
import 'package:musicmind/main.dart';

// Explicit synthetic fixtures used only for widget renders, never in the app.
class _PreviewCapture implements AudioCapture {
  void Function(PcmFrame)? emit;
  @override
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  ) async => emit = onFrame;
  @override
  Future<void> stop() async {}
  void tone(double hz) => emit!(
    PcmFrame(
      Float32List.fromList(
        List.generate(4096, (i) => .6 * math.sin(2 * math.pi * hz * i / 48000)),
      ),
      48000,
    ),
  );
}

void main() {
  for (final size in [
    const Size(320, 1000),
    const Size(360, 740),
    const Size(360, 800),
    const Size(393, 852),
    const Size(430, 932),
    const Size(1440, 1100),
  ]) {
    final width = size.width;
    testWidgets('workspace visual preview $width', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      if (width < 600) {
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        addTearDown(tester.view.resetPadding);
      }
      if (width == 320) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      await tester.runAsync(() async {
        for (final font in {
          'Roboto': 'C:/Windows/Fonts/segoeui.ttf',
          'monospace': 'C:/Windows/Fonts/consola.ttf',
          'MaterialIcons':
              'C:/Project/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
        }.entries) {
          final bytes = await File(font.value).readAsBytes();
          await (FontLoader(
            font.key,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        }
      });
      // This is a widget-test render tool, kept outside test/ for file IO.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      // Authored fixture for the real saved-song reader, never a catalogue.
      final song = store.create(
        'Cântare de verificare',
        '',
        chart: ChartHistory.first(
          'Strofă\n[Am]Pașii [E7/G#]mei\n\nRefren\n[Dm7]Cântă [G7]mai departe',
          const ChartOptions(source: 'A', target: 'A', mode: KeyMode.minor),
        ),
      );
      await store.writeProjects([song]);
      final boundary = GlobalKey();
      final capture = _PreviewCapture();
      Future<void> snapshot(String name) async {
        expect(tester.takeException(), isNull);
        // Repaint retained layers as well: route changes can otherwise leave
        // the unchanged app bar absent from offscreen toImage captures.
        void repaint(RenderObject object) {
          object.markNeedsPaint();
          object.visitChildren(repaint);
        }

        repaint(boundary.currentContext!.findRenderObject()!);
        await tester.pump();
        await tester.runAsync(() async {
          final frame =
              await (boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('../.tooling/design-review/previews');
          await dir.create(recursive: true);
          await File(
            '${dir.path}/$name-${width.toInt()}x${size.height.toInt()}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          frame.dispose();
        });
      }

      router.go('/tuner');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(store),
            captureFactoryProvider.overrideWithValue(() => capture),
          ],
          child: RepaintBoundary(key: boundary, child: const MusicMindApp()),
        ),
      );
      await tester.pumpAndSettle();
      await snapshot('tuner');
      await tester.ensureVisible(find.text('Start Tuner'));
      await tester.tap(find.text('Start Tuner'));
      await tester.pump();
      capture.tone(82.4069);
      await tester.pumpAndSettle();
      await snapshot('tuner-live-synthetic');
      for (var i = 0; i < 12; i++) {
        capture.tone(80.5);
      }
      await tester.pumpAndSettle();
      await snapshot('tuner-flat-synthetic');
      capture.emit!(PcmFrame(Float32List(4096), 48000));
      await tester.pumpAndSettle();
      await snapshot('tuner-held-synthetic');
      await tester.tap(find.text('Stop Tuner'));
      await tester.pumpAndSettle();
      for (final route in ['/songs', '/tools', '/transcribe']) {
        router.go(route);
        await tester.pumpAndSettle();
        await snapshot(route.substring(1));
        if (route == '/songs') {
          await tester.ensureVisible(find.text(song.title));
          await tester.tap(find.text(song.title));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Transpose +'));
          await tester.pumpAndSettle();
          await snapshot('song-reader-minor');
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        if (route == '/transcribe') {
          await tester.ensureVisible(
            find.text('Show illustrative sample score'),
          );
          await tester.tap(find.byType(Switch));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const ValueKey('sample-score-scroll')),
          );
          await tester.pumpAndSettle();
          await snapshot('score-example');
        }
      }
    });
  }
}
