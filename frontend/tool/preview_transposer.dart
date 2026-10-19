// Run: flutter test tool/preview_transposer.dart
// Writes local QA screenshots to ../.tooling/phase3-preview/.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/design.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/screens.dart';
import 'package:musicmind/features/transpose/screen.dart';
import 'package:musicmind/features/transpose/session.dart';

void main() {
  for (final width in [320.0, 1440.0]) {
    testWidgets('transposer preview $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        for (final font in {
          'Roboto': 'C:/Windows/Fonts/segoeui.ttf',
          'Segoe UI': 'C:/Windows/Fonts/segoeui.ttf',
          'monospace': 'C:/Windows/Fonts/consola.ttf',
          'MaterialIcons':
              '../.tooling/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
        }.entries) {
          final bytes = await File(font.value).readAsBytes();
          await (FontLoader(
            font.key,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        }
      });
      // This is a Flutter test kept outside test/ so PNG IO is not compiled for Web tests.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final container = ProviderContainer(
        overrides: [storeProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      container
          .read(transposeSessionProvider.notifier)
          .edit(
            text:
                '[Cmaj7]Morning [G/B]light\n[Am7]Find a [Fadd9]line\n[Dm9]Let it [G7(b9)]rise [C6/9/E]again',
          );
      final boundary = GlobalKey();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: Design.theme(Brightness.dark),
            home: RepaintBoundary(
              key: boundary,
              child: const AppShell(
                path: '/transpose',
                child: TransposeScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> capture(String name) async {
        await tester.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('../.tooling/phase3-preview');
          await dir.create(recursive: true);
          await File(
            '${dir.path}/$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('top-${width.toInt()}');
      await tester.ensureVisible(find.text('Transpose'));
      await tester.tap(find.text('Transpose'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Transposed chart'));
      await tester.pumpAndSettle();
      await capture('output-${width.toInt()}');
      expect(tester.takeException(), isNull);
    });
  }
}
