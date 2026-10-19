import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/features/tuner/pitch.dart';

void main() {
  PitchEstimate note(double midi) =>
      PitchEstimate(midiToFrequency(midi), .98, .02);
  test(
    'single octave outlier does not move pitch, sustained new string does',
    () {
      final tracker = PitchTracker();
      tracker.update(note(40), .085);
      expect(
        frequencyToMidi(tracker.update(note(52), .085)!.frequency),
        closeTo(40, .01),
      );
      expect(tracker.holding, isTrue);
      expect(
        frequencyToMidi(tracker.update(note(40), .085)!.frequency),
        closeTo(40, .01),
      );
      tracker.update(note(45), .085);
      expect(
        frequencyToMidi(tracker.update(note(45), .085)!.frequency),
        closeTo(45, .01),
      );
    },
  );
  test('hold expires and reset removes all prior readings', () {
    final tracker = PitchTracker();
    expect(tracker.update(null, .1), isNull);
    tracker.update(note(40), .1);
    expect(tracker.update(null, .4), isNotNull);
    expect(tracker.update(null, .51), isNull);
    expect(tracker.holding, isFalse);
    tracker.update(note(45), .1);
    tracker.reset();
    expect(tracker.update(null, .1), isNull);
  });
  test('median smoothing reduces jitter while allowing gradual tuning', () {
    final tracker = PitchTracker();
    tracker.update(note(40), .085);
    tracker.update(note(40.12), .085);
    final result = tracker.update(note(39.88), .085)!;
    expect((frequencyToMidi(result.frequency) - 40).abs(), lessThan(.06));
    for (var i = 0; i < 20; i++) {
      tracker.update(note(40.3), .085);
    }
    expect(
      frequencyToMidi(tracker.update(note(40.3), .085)!.frequency),
      closeTo(40.3, .01),
    );
  });
}
