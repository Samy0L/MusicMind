import 'dart:js_interop';
import 'capture_contract.dart';

@JS('musicmindAudio.create')
external JSObject _create();
@JS('musicmindAudio.start')
external JSPromise<JSAny?> _start(
  JSObject session,
  JSFunction onFrame,
  JSFunction onError,
);
@JS('musicmindAudio.stop')
external JSPromise<JSAny?> _stop(JSObject session);
AudioCapture createAudioCapture() => BrowserCapture();

class BrowserCapture implements AudioCapture {
  final JSObject session = _create();
  @override
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  ) async {
    try {
      await _start(
        session,
        ((JSFloat32Array samples, JSNumber rate) {
          onFrame(PcmFrame(samples.toDart, rate.toDartInt));
        }).toJS,
        ((JSString message) {
          onError(message.toDart);
        }).toJS,
      ).toDart;
    } catch (_) {
      throw StateError(
        'Microphone could not start. Allow microphone access in browser site settings, use HTTPS or localhost, use a browser with AudioWorklet support, and check that an input device is connected.',
      );
    }
  }

  @override
  Future<void> stop() async {
    await _stop(session).toDart;
  }
}
