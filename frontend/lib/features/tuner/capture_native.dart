import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'capture_contract.dart';

AudioCapture createAudioCapture() => AndroidCapture();

class AndroidCapture implements AudioCapture {
  static const methods = MethodChannel('ai.musicmind/microphone');
  static const events = EventChannel('ai.musicmind/pcm');
  StreamSubscription<dynamic>? subscription;
  @override
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError(
        'Microphone capture is supported on Android and Web.',
      );
    }
    subscription = events.receiveBroadcastStream().listen(
      (event) {
        final data = event as Map;
        final bytes = data['samples'] as Uint8List;
        final view = ByteData.sublistView(bytes);
        final samples = Float32List(bytes.length ~/ 2);
        for (var i = 0; i < samples.length; i++) {
          samples[i] = view.getInt16(i * 2, Endian.little) / 32768;
        }
        onFrame(PcmFrame(samples, data['sampleRate'] as int));
      },
      onError: (Object _) => onError(
        'Microphone interrupted. Stop and restart the tuner; check Android microphone permission.',
      ),
    );
    try {
      await methods.invokeMethod<void>('start');
    } on PlatformException catch (error) {
      await stop();
      throw StateError(error.message ?? 'Microphone access failed.');
    }
  }

  @override
  Future<void> stop() async {
    await subscription?.cancel();
    subscription = null;
    if (defaultTargetPlatform == TargetPlatform.android) {
      await methods.invokeMethod<void>('stop');
    }
  }
}
