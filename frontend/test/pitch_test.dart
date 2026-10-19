import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/features/tuner/pitch.dart';

// Synthetic test fixtures only; never used by application capture adapters.
Float32List tone(
  double hz, {
  int rate = 48000,
  double detune = 0,
  double fundamental = 0.6,
  double overtone = 0,
  double dc = 0,
  int seed = 7,
  double noise = 0,
}) {
  final random = math.Random(seed);
  return Float32List.fromList(
    List.generate(4096, (i) {
      final angle = 2 * math.pi * hz * math.pow(2, detune / 1200) * i / rate;
      return dc +
          fundamental * math.sin(angle) +
          overtone * math.sin(angle * 2) +
          noise * (random.nextDouble() * 2 - 1);
    }),
  );
}

void main() {
  const yin = YinEstimator();
  for (final rate in [44100, 48000]) {
    for (final note in [28, 38, 40, 45, 50, 55, 59, 64, 69, 88]) {
      test('YIN isolated ${midiName(note)} at $rate Hz sample rate', () {
        final frequency = midiToFrequency(note);
        final estimate = yin.estimate(tone(frequency, rate: rate), rate);
        expect(estimate, isNotNull);
        expect(
          (frequencyToMidi(estimate!.frequency) - note).abs() * 100,
          lessThan(4),
        );
      });
    }
  }
  test('detuning, DC and moderate noise preserve pitch', () {
    final estimate = yin.estimate(
      tone(midiToFrequency(40), detune: -17, dc: 0.2, noise: 0.02),
      48000,
    )!;
    expect((frequencyToMidi(estimate.frequency) - 40) * 100, closeTo(-17, 4));
  });
  test('strong second harmonic retains measurable fundamental', () {
    final estimate = yin.estimate(
      tone(midiToFrequency(40), fundamental: 0.15, overtone: 0.7),
      48000,
    )!;
    expect(frequencyToMidi(estimate.frequency), closeTo(40, 0.05));
  });
  test('quiet decaying string remains detectable above the noise gate', () {
    final estimate = yin.estimate(
      tone(midiToFrequency(40), fundamental: 0.006, noise: 0.0003),
      48000,
    );
    expect(estimate, isNotNull);
    expect(frequencyToMidi(estimate!.frequency), closeTo(40, 0.05));
  });
  test('silence, DC, low level and non-periodic noise return no pitch', () {
    expect(yin.estimate(Float32List(4096), 48000), isNull);
    expect(
      yin.estimate(Float32List.fromList(List.filled(4096, 0.5)), 48000),
      isNull,
    );
    expect(yin.estimate(tone(440, fundamental: 0.001), 48000), isNull);
    expect(yin.estimate(tone(440, fundamental: 0, noise: 0.5), 48000), isNull);
  });
  test('calibration, spellings and preset targets are explicit', () {
    expect(frequencyToMidi(442, a4: 442), closeTo(69, 1e-9));
    expect(midiToFrequency(69, a4: 442), 442);
    expect(parseNote('Bb2'), 46);
    expect(parseNote('F#3'), 54);
    expect(() => parseNote('H2'), throwsFormatException);
    expect(tuningPresets['Standard']!.map(midiName), [
      'E2',
      'A2',
      'D3',
      'G3',
      'B3',
      'E4',
    ]);
    expect(tuningPresets['Open D'], [38, 45, 50, 54, 57, 62]);
  });
}
