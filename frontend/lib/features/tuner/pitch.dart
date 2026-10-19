import 'dart:math' as math;
import 'dart:typed_data';

class PitchEstimate {
  const PitchEstimate(this.frequency, this.periodicity, this.rms);
  final double frequency, periodicity, rms;
}

/// YIN with cumulative mean normalized difference and parabolic interpolation.
/// Confidence is periodicity, not a calibrated probability of musical correctness.
/// Frames are low-pass filtered before integer decimation to reduce CPU cost.
class YinEstimator {
  const YinEstimator({
    this.minHz = 35,
    this.maxHz = 1400,
    this.noiseFloor = 0.003,
  });
  final double minHz, maxHz, noiseFloor;
  PitchEstimate? estimate(Float32List samples, int sampleRate) {
    if (sampleRate < 8000 || samples.length < 512) return null;
    var sum = 0.0;
    var square = 0.0;
    for (final value in samples) {
      if (!value.isFinite) return null;
      sum += value;
      square += value * value;
    }
    final mean = sum / samples.length;
    final rms = math.sqrt(math.max(0, square / samples.length - mean * mean));
    if (rms < noiseFloor) return null;
    final factor = math.max(1, sampleRate ~/ 12000);
    final rate = sampleRate / factor;
    const taps = 31;
    final kernel = Float64List(taps);
    final cutoff = 0.42 / factor;
    var kernelSum = 0.0;
    for (var i = 0; i < taps; i++) {
      final x = i - (taps - 1) / 2;
      final sinc = x == 0
          ? 2 * cutoff
          : math.sin(2 * math.pi * cutoff * x) / (math.pi * x);
      kernel[i] = sinc * (0.54 - 0.46 * math.cos(2 * math.pi * i / (taps - 1)));
      kernelSum += kernel[i];
    }
    final length = (samples.length - taps) ~/ factor;
    final data = Float64List(length);
    for (var i = 0; i < length; i++) {
      var value = 0.0;
      for (var j = 0; j < taps; j++) {
        value += (samples[i * factor + j] - mean) * kernel[j];
      }
      data[i] = value / kernelSum;
    }
    final window = length ~/ 2;
    final minLag = math.max(2, (rate / maxHz).floor());
    final maxLag = math.min(window - 1, (rate / minHz).ceil());
    if (maxLag <= minLag) return null;
    final difference = Float64List(maxLag + 1);
    var cumulative = 0.0;
    difference[0] = 1;
    for (var lag = 1; lag <= maxLag; lag++) {
      var value = 0.0;
      for (var i = 0; i < window; i++) {
        final delta = data[i] - data[i + lag];
        value += delta * delta;
      }
      cumulative += value;
      difference[lag] = cumulative == 0 ? 1 : value * lag / cumulative;
    }
    var candidate = -1;
    for (var lag = minLag; lag < maxLag; lag++) {
      if (difference[lag] < 0.15) {
        while (lag + 1 <= maxLag && difference[lag + 1] < difference[lag]) {
          lag++;
        }
        candidate = lag;
        break;
      }
    }
    if (candidate < 0) return null;
    // A strong second/third harmonic can create an early dip. Prefer a longer
    // period only if it explains substantially more of the signal. A missing
    // fundamental is intrinsically ambiguous; this is not an octave guarantee.
    if (difference[candidate] > 0.015) {
      for (var multiple = 2; multiple <= 3; multiple++) {
        final center = candidate * multiple;
        if (center + 1 > maxLag) break;
        var best = center;
        for (var lag = center - 1; lag <= center + 1; lag++) {
          if (difference[lag] < difference[best]) best = lag;
        }
        if (difference[best] < difference[candidate] * 0.3) {
          candidate = best;
          break;
        }
      }
    }
    final periodicity = (1 - difference[candidate]).clamp(0.0, 1.0);
    if (periodicity < 0.9 || candidate >= maxLag) return null;
    final left = difference[candidate - 1],
        middle = difference[candidate],
        right = difference[candidate + 1];
    final denominator = left - 2 * middle + right;
    final offset = denominator.abs() < 1e-12
        ? 0.0
        : (0.5 * (left - right) / denominator).clamp(-1.0, 1.0);
    // Refine the period in the original PCM. At high frequencies an integer
    // decimated lag represents several cents even after parabolic interpolation.
    // Search only near the selected YIN period, preserving the harmonic decision.
    final approximate = ((candidate + offset) * factor).round();
    final rawDifference = <int, double>{};
    final rawWindow = samples.length ~/ 2;
    for (
      var lag = math.max(2, approximate - 3);
      lag <= math.min(rawWindow - 1, approximate + 3);
      lag++
    ) {
      var value = 0.0;
      for (var i = 0; i < rawWindow; i++) {
        final delta = samples[i] - samples[i + lag];
        value += delta * delta;
      }
      rawDifference[lag] = value;
    }
    var best = approximate;
    for (final lag in rawDifference.keys) {
      if (rawDifference[lag]! < (rawDifference[best] ?? double.infinity)) {
        best = lag;
      }
    }
    var rawOffset = 0.0;
    if (rawDifference.containsKey(best - 1) &&
        rawDifference.containsKey(best + 1)) {
      final l = rawDifference[best - 1]!,
          m = rawDifference[best]!,
          r = rawDifference[best + 1]!;
      final divisor = l - 2 * m + r;
      if (divisor.abs() > 1e-12) {
        rawOffset = (0.5 * (l - r) / divisor).clamp(-1.0, 1.0);
      }
    }
    final frequency = sampleRate / (best + rawOffset);
    if (frequency < minHz || frequency > maxHz) return null;
    return PitchEstimate(frequency, periodicity, rms);
  }
}

/// Bounded display hold and log-frequency smoothing, independent of capture/UI.
/// Missing estimates never become new measurements. Large changes need two
/// agreeing frames so a single overtone/attack cannot move the display.
class PitchTracker {
  final _notes = <double>[];
  double? _smoothed, _pending;
  double _missingSeconds = 0;
  PitchEstimate? _last;
  bool get holding => _last != null && _missingSeconds > 0;

  void reset() {
    _notes.clear();
    _smoothed = _pending = null;
    _missingSeconds = 0;
    _last = null;
  }

  PitchEstimate? update(PitchEstimate? input, double seconds) {
    if (input == null) {
      _missingSeconds += seconds;
      if (_missingSeconds >= 0.9) reset();
      return _last;
    }
    final note = frequencyToMidi(input.frequency);
    if (_smoothed != null && (note - _smoothed!).abs() > 0.8) {
      if (_pending == null || (note - _pending!).abs() > 0.4) {
        _pending = note;
        return update(null, seconds);
      }
      _notes.clear();
      _smoothed = null;
    }
    _pending = null;
    _missingSeconds = 0;
    _notes.add(note);
    if (_notes.length > 5) _notes.removeAt(0);
    final sorted = [..._notes]..sort();
    final median = sorted[sorted.length ~/ 2];
    _smoothed = _smoothed == null
        ? median
        : _smoothed! + 0.4 * (median - _smoothed!);
    return _last = PitchEstimate(
      midiToFrequency(_smoothed!),
      input.periodicity,
      input.rms,
    );
  }
}

double frequencyToMidi(double frequency, {double a4 = 440}) =>
    69 + 12 * math.log(frequency / a4) / math.ln2;
double midiToFrequency(num midi, {double a4 = 440}) =>
    a4 * math.pow(2, (midi - 69) / 12);
String midiName(int midi) =>
    '${['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'][midi % 12]}${midi ~/ 12 - 1}';
int parseNote(String value) {
  final match = RegExp(r'^([A-Ga-g])([#b]?)([0-8])$').firstMatch(value.trim());
  if (match == null) {
    throw const FormatException(
      'Use note names with octaves, such as E2 or Bb2.',
    );
  }
  final natural = {
    'C': 0,
    'D': 2,
    'E': 4,
    'F': 5,
    'G': 7,
    'A': 9,
    'B': 11,
  }[match[1]!.toUpperCase()]!;
  final accidental = match[2] == '#'
      ? 1
      : match[2] == 'b'
      ? -1
      : 0;
  final midi = (int.parse(match[3]!) + 1) * 12 + natural + accidental;
  if (midi < 28 || midi > 88) {
    throw const FormatException('Tuning notes must be E1 through E6.');
  }
  return midi;
}

const tuningPresets = <String, List<int>>{
  'Standard': [40, 45, 50, 55, 59, 64],
  'Drop D': [38, 45, 50, 55, 59, 64],
  'DADGAD': [38, 45, 50, 55, 57, 62],
  'Half-step down': [39, 44, 49, 54, 58, 63],
  'Full-step down': [38, 43, 48, 53, 57, 62],
  'Open G': [38, 43, 50, 55, 59, 62],
  'Open D': [38, 45, 50, 54, 57, 62],
};
