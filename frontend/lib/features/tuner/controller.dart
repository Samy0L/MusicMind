import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'capture.dart';
import 'pitch.dart';

final captureFactoryProvider = Provider<AudioCapture Function()>(
  (ref) => createAudioCapture,
);
final tunerProvider = NotifierProvider.autoDispose<TunerController, TunerState>(
  TunerController.new,
);

enum TunerStatus { stopped, requesting, listening, error }

class TunerState {
  const TunerState({
    this.status = TunerStatus.stopped,
    this.pitch,
    this.waveform = const [],
    this.message,
    this.holding = false,
  });
  final TunerStatus status;
  final PitchEstimate? pitch;
  final List<double> waveform;
  final String? message;
  final bool holding;
}

class TunerController extends Notifier<TunerState> {
  AudioCapture? active;
  int generation = 0;
  final tracker = PitchTracker();
  Timer? watchdog;
  @override
  TunerState build() {
    ref.onDispose(() {
      generation++;
      watchdog?.cancel();
      unawaited(_release(active));
      active = null;
    });
    return const TunerState();
  }

  Future<void> _release(AudioCapture? capture) async {
    try {
      await capture?.stop();
    } catch (_) {
      /* Capture may already have been released by the OS. */
    }
  }

  Future<void> start() async {
    if (state.status == TunerStatus.requesting ||
        state.status == TunerStatus.listening) {
      return;
    }
    final token = ++generation;
    late final AudioCapture capture;
    try {
      capture = ref.read(captureFactoryProvider)();
    } catch (_) {
      state = const TunerState(
        status: TunerStatus.error,
        message:
            'Microphone adapter unavailable. Reload the app in a supported browser or Android device.',
      );
      return;
    }
    active = capture;
    tracker.reset();
    state = const TunerState(status: TunerStatus.requesting);
    try {
      await capture.start(
        (frame) {
          if (token != generation || state.status != TunerStatus.listening) {
            return;
          }
          armWatchdog(token, capture);
          final pitch = const YinEstimator().estimate(
            frame.samples,
            frame.sampleRate,
          );
          final stable = tracker.update(
            pitch,
            frame.samples.length / frame.sampleRate,
          );
          final waveform = <double>[];
          final step = (frame.samples.length / 160).ceil();
          for (var i = 0; i < frame.samples.length; i += step) {
            waveform.add(frame.samples[i]);
          }
          state = TunerState(
            status: TunerStatus.listening,
            pitch: stable,
            holding: tracker.holding,
            waveform: waveform,
          );
        },
        (message) {
          if (token != generation) return;
          generation++;
          watchdog?.cancel();
          active = null;
          tracker.reset();
          unawaited(_release(capture));
          state = TunerState(status: TunerStatus.error, message: message);
        },
      );
      if (token != generation) {
        await _release(capture);
        return;
      }
      state = const TunerState(status: TunerStatus.listening);
      armWatchdog(token, capture);
    } catch (error) {
      await _release(capture);
      if (token != generation) return;
      active = null;
      state = TunerState(
        status: TunerStatus.error,
        message: error is StateError
            ? error.message
            : 'Microphone unavailable. Use Android or a browser with AudioWorklet support, check permission, and retry.',
      );
    }
  }

  void armWatchdog(int token, AudioCapture capture) {
    watchdog?.cancel();
    watchdog = Timer(const Duration(seconds: 3), () {
      if (token != generation) return;
      generation++;
      active = null;
      tracker.reset();
      state = const TunerState(
        status: TunerStatus.error,
        message:
            'No microphone samples received. Check your input device and restart the tuner.',
      );
      unawaited(_release(capture));
    });
  }

  Future<void> stop() async {
    generation++;
    watchdog?.cancel();
    final previous = active;
    active = null;
    tracker.reset();
    state = const TunerState();
    await _release(previous);
  }
}
