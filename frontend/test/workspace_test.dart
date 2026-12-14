import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/tuner/capture_contract.dart';
import 'package:musicmind/features/tuner/controller.dart';
import 'package:musicmind/features/tuner/screen.dart';
import 'package:musicmind/main.dart';

class NavigationCapture implements AudioCapture {
  int starts = 0, stops = 0;
  void Function(PcmFrame)? emit;
  @override
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  ) async {
    starts++;
    emit = onFrame;
  }

  @override
  Future<void> stop() async {
    stops++;
  }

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
  testWidgets(
    'Android back returns to tuner and preview results stay explicit',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      router.go('/tools');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const MusicMindApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/tuner');
      router.go('/transcribe');
      await tester.pumpAndSettle();
      expect(find.textContaining('no job started'), findsOneWidget);
      await tester.ensureVisible(find.text('Show illustrative sample score'));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('SAMPLE ONLY'), findsOneWidget);
      expect(find.textContaining('Sample key: C major'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'swipes and tabs retain capture, live gauge and tuner widget state',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final capture = NavigationCapture();
      router.go('/');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(store),
            captureFactoryProvider.overrideWithValue(() => capture),
          ],
          child: const MusicMindApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/tuner');
      final originalState = tester.state(find.byType(TunerScreen));
      await tester.ensureVisible(find.text('Start Tuner'));
      await tester.tap(find.text('Start Tuner'));
      await tester.pump();
      capture.tone(440);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('440.0'), findsWidgets);
      expect(find.textContaining('Tuned'), findsNothing);
      final gauge = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<NeedlePainter>()
          .single;
      expect(gauge.active, isTrue);
      // Synthetic E2 must be accepted by the existing tracker before confirming.
      for (var i = 0; i < 8; i++) {
        capture.tone(82.4069);
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Tuned'), findsOneWidget);
      expect(find.text('E'), findsWidgets);
      await tester.drag(find.byType(PageView), const Offset(650, 0));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/songs');
      expect(capture.starts, 1);
      expect(capture.stops, 0);
      capture.tone(440);
      await tester.tap(find.text('Tools').last);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/tools');
      capture.tone(440);
      await tester.drag(find.byType(PageView), const Offset(650, 0));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/tuner');
      expect(tester.state(find.byType(TunerScreen)), same(originalState));
      expect(capture.starts, 1);
      expect(capture.stops, 0);
      capture.tone(440);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(find.text('Stop Tuner'));
      await tester.tap(find.text('Stop Tuner'));
      await tester.pumpAndSettle();
      expect(capture.stops, 1);
      expect(find.text('Start Tuner'), findsOneWidget);
      await tester.ensureVisible(find.text('Start Tuner'));
      await tester.tap(find.text('Start Tuner'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(capture.starts, 2);
      expect(capture.stops, 2);
    },
  );

  testWidgets(
    'library search, favorites and demo transposition use real theory',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      router.go('/songs');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const MusicMindApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'nou');
      await tester.pumpAndSettle();
      expect(find.text('Un drum nou'), findsOneWidget);
      expect(find.text('Lumina dimineții'), findsNothing);
      await tester.tap(find.byTooltip('Add favorite'));
      await tester.pumpAndSettle();
      expect(store.preferences.getStringList('musicmind.songFavorites'), [
        'demo-road',
      ]);
      await tester.tap(find.text('Un drum nou'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Transpose +'));
      await tester.pumpAndSettle();
      expect(find.text('Db'), findsOneWidget);
      expect(find.textContaining('Bbm'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
