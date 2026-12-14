import 'dart:async';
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

// Synthetic PCM verifies presentation wiring, not microphone/device accuracy.
class _DesignCapture implements AudioCapture {
  int starts = 0;
  int stops = 0;
  void Function(PcmFrame)? emit;
  void Function(String)? fail;
  Completer<void>? permission;

  @override
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  ) async {
    starts++;
    emit = onFrame;
    fail = onError;
    if (permission != null) await permission!.future;
  }

  @override
  Future<void> stop() async => stops++;

  void tone(double frequency) => emit!(
    PcmFrame(
      Float32List.fromList(
        List.generate(
          4096,
          (i) => .6 * math.sin(2 * math.pi * frequency * i / 48000),
        ),
      ),
      48000,
    ),
  );
}

Future<void> _mount(WidgetTester tester, _DesignCapture capture) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore(await SharedPreferences.getInstance());
  router.go('/tuner');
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
}

NeedlePainter _gauge(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<NeedlePainter>()
    .single;

void main() {
  testWidgets(
    'portrait string targets stay touchable and Auto restores detection',
    (tester) async {
      final capture = _DesignCapture();
      await _mount(tester, capture);
      expect(_gauge(tester).active, isFalse);
      expect(find.textContaining(' Hz'), findsNothing);
      for (var index = 0; index < 6; index++) {
        final target = find.byKey(ValueKey('tuner-string-$index'));
        expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
        expect(target.hitTestable(), findsOneWidget);
      }
      // Lock to high E, then supply an actual estimator input at low E.
      await tester.tap(find.byKey(const ValueKey('tuner-string-5')));
      await tester.pump();
      await tester.tap(find.text('Start Tuner'));
      await tester.pump();
      capture.tone(82.4069);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.widget<GuitarStrings>(find.byType(GuitarStrings)).highlighted,
        5,
      );
      expect(_gauge(tester).cents, -50);
      expect(find.textContaining('Tuned'), findsNothing);
      await tester.tap(find.text('Auto String'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.widget<GuitarStrings>(find.byType(GuitarStrings)).highlighted,
        0,
      );
      expect(_gauge(tester).cents, closeTo(0, .2));
      expect(find.textContaining('Tuned'), findsOneWidget);
      expect(capture.starts, 1);
      expect(capture.stops, 0);
      // Brief rejected input must visibly remain a held reading, not confirmation.
      capture.emit!(PcmFrame(Float32List(4096), 48000));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Last reading'), findsOneWidget);
      expect(find.textContaining('Tuned'), findsNothing);
      await tester.tap(find.text('Stop Tuner'));
      await tester.pump();
      expect(capture.stops, 1);
      expect(find.textContaining(' Hz'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('large text keeps the active cents dial full width', (
    tester,
  ) async {
    final capture = _DesignCapture();
    await _mount(tester, capture);
    tester.view.physicalSize = const Size(320, 1000);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start Tuner'));
    await tester.tap(find.text('Start Tuner'));
    await tester.pump();
    capture.tone(82.4069);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final dial = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is NeedlePainter,
    );
    expect(tester.getSize(dial).width, greaterThanOrEqualTo(250));
    expect(tester.getSize(dial).height, greaterThanOrEqualTo(100));
    expect(_gauge(tester).active, isTrue);
    expect(find.text('E2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Stop Tuner'));
    await tester.tap(find.text('Stop Tuner'));
    await tester.pump();
  });

  testWidgets('permission cancellation and errors remain actionable', (
    tester,
  ) async {
    final capture = _DesignCapture()..permission = Completer<void>();
    await _mount(tester, capture);
    await tester.tap(find.text('Start Tuner'));
    await tester.pump();
    expect(find.textContaining('Allow microphone access'), findsOneWidget);
    expect(
      find.text('Cancel microphone request').hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel microphone request'));
    capture.permission!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Start Tuner'), findsOneWidget);
    expect(_gauge(tester).active, isFalse);
    capture.permission = null;
    await tester.tap(find.text('Start Tuner'));
    await tester.pump();
    capture.fail!('Microphone permission denied. Enable it in Settings.');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Enable it in Settings.').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Start Tuner').hitTestable(), findsOneWidget);
    expect(find.textContaining(' Hz'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding still releases the retained microphone', (
    tester,
  ) async {
    final capture = _DesignCapture();
    await _mount(tester, capture);
    await tester.tap(find.text('Start Tuner'));
    await tester.pump();
    capture.tone(110);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(capture.stops, 1);
    expect(find.text('Start Tuner'), findsOneWidget);
    expect(_gauge(tester).active, isFalse);
    expect(find.textContaining(' Hz'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(capture.starts, 1);
  });
}
