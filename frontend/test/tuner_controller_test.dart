import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicmind/features/tuner/capture_contract.dart';
import 'package:musicmind/features/tuner/controller.dart';

class TestCapture implements AudioCapture {
  void Function(PcmFrame)? emit;
  void Function(String)? fail;
  bool stopped = false;
  Completer<void>? pending;
  @override
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  ) async {
    emit = onFrame;
    fail = onError;
    if (pending != null) await pending!.future;
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }
}

void main() {
  test(
    'no fabricated pitch, brief dropout holds, sustained silence clears',
    () async {
      final capture = TestCapture();
      final container = ProviderContainer(
        overrides: [captureFactoryProvider.overrideWithValue(() => capture)],
      );
      final subscription = container.listen(tunerProvider, (_, _) {});
      addTearDown(() {
        subscription.close();
        container.dispose();
      });
      final controller = container.read(tunerProvider.notifier);
      await controller.start();
      expect(container.read(tunerProvider).pitch, isNull);
      capture.emit!(
        PcmFrame(
          Float32List.fromList(
            List.generate(
              4096,
              (i) => 0.6 * math.sin(2 * math.pi * 440 * i / 48000),
            ),
          ),
          48000,
        ),
      );
      expect(container.read(tunerProvider).pitch!.frequency, closeTo(440, 1));
      capture.emit!(PcmFrame(Float32List(4096), 48000));
      expect(container.read(tunerProvider).holding, isTrue);
      expect(container.read(tunerProvider).pitch, isNotNull);
      for (var i = 0; i < 11; i++) {
        capture.emit!(PcmFrame(Float32List(4096), 48000));
      }
      expect(container.read(tunerProvider).pitch, isNull);
      await controller.stop();
      expect(capture.stopped, isTrue);
      expect(container.read(tunerProvider).status, TunerStatus.stopped);
    },
  );
  test('cancel during permission prompt cannot revive capture', () async {
    final capture = TestCapture()..pending = Completer<void>();
    final container = ProviderContainer(
      overrides: [captureFactoryProvider.overrideWithValue(() => capture)],
    );
    final subscription = container.listen(tunerProvider, (_, _) {});
    addTearDown(() {
      subscription.close();
      container.dispose();
    });
    final controller = container.read(tunerProvider.notifier);
    final start = controller.start();
    await controller.stop();
    capture.pending!.complete();
    await start;
    expect(container.read(tunerProvider).status, TunerStatus.stopped);
    expect(capture.stopped, isTrue);
  });
  test('capture failure is actionable and clears any reading', () async {
    final capture = TestCapture();
    final container = ProviderContainer(
      overrides: [captureFactoryProvider.overrideWithValue(() => capture)],
    );
    final subscription = container.listen(tunerProvider, (_, _) {});
    addTearDown(() {
      subscription.close();
      container.dispose();
    });
    await container.read(tunerProvider.notifier).start();
    capture.fail!('Microphone permission denied. Enable it in Settings.');
    expect(container.read(tunerProvider).status, TunerStatus.error);
    expect(container.read(tunerProvider).pitch, isNull);
    expect(container.read(tunerProvider).message, contains('Settings'));
  });

  testWidgets('stalled capture expires instead of holding a reading', (
    tester,
  ) async {
    final capture = TestCapture();
    final container = ProviderContainer(
      overrides: [captureFactoryProvider.overrideWithValue(() => capture)],
    );
    final subscription = container.listen(tunerProvider, (_, _) {});
    await container.read(tunerProvider.notifier).start();
    await tester.pump(const Duration(seconds: 4));
    expect(container.read(tunerProvider).status, TunerStatus.error);
    expect(
      container.read(tunerProvider).message,
      contains('No microphone samples'),
    );
    expect(capture.stopped, isTrue);
    subscription.close();
    container.dispose();
  });
}
