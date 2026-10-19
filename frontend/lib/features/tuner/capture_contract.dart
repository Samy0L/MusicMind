import 'dart:typed_data';

class PcmFrame {
  const PcmFrame(this.samples, this.sampleRate);
  final Float32List samples;
  final int sampleRate;
}

abstract interface class AudioCapture {
  Future<void> start(
    void Function(PcmFrame) onFrame,
    void Function(String) onError,
  );
  Future<void> stop();
}
