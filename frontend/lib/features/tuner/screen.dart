import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../screens.dart' show PageBody;
import '../state.dart';
import 'controller.dart';
import 'pitch.dart';

class TunerScreen extends ConsumerStatefulWidget {
  const TunerScreen({super.key});
  @override
  ConsumerState<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends ConsumerState<TunerScreen>
    with WidgetsBindingObserver {
  String tuning = 'Standard';
  List<int> custom = [...tuningPresets['Standard']!];
  int? selectedString;
  bool chromatic = false;
  final customInput = TextEditingController(text: 'E2 A2 D3 G3 B3 E4');
  String? customError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    customInput.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      ref.read(tunerProvider.notifier).stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(tunerProvider);
    final a4 = ref.watch(settingsProvider).a4;
    final notes = tuning == 'Custom' ? custom : tuningPresets[tuning]!;
    final pitch = audio.pitch;
    final midi = pitch == null
        ? null
        : frequencyToMidi(pitch.frequency, a4: a4);
    var nearest = 0;
    if (midi != null) {
      for (var i = 1; i < notes.length; i++) {
        if ((notes[i] - midi).abs() < (notes[nearest] - midi).abs()) {
          nearest = i;
        }
      }
    }
    final target = chromatic
        ? (midi?.round() ?? 69)
        : notes[selectedString ?? nearest];
    final cents = midi == null ? null : (midi - target) * 100;
    final inTune = cents != null && cents.abs() <= 5 && !audio.holding;
    final active =
        audio.status == TunerStatus.listening ||
        audio.status == TunerStatus.requesting;
    final color = inTune
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.secondary;
    return PageBody(
      title: 'Guitar Tuner',
      subtitle: 'Local chromatic pitch tracking. No audio leaves your device.',
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        pitch == null ? '—' : midiName(midi!.round()),
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              color: color,
                              fontSize: 76,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        pitch == null
                            ? 'Play one string clearly'
                            : '${pitch.frequency.toStringAsFixed(2)} Hz',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: cents?.clamp(-50.0, 50.0) ?? 0),
                        duration: const Duration(milliseconds: 180),
                        builder: (context, value, _) => SizedBox(
                          height: 110,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: NeedlePainter(
                              value,
                              cents != null,
                              color,
                              Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        cents == null
                            ? 'Waiting for a stable pitch'
                            : audio.holding
                            ? 'Last reading ? pluck again'
                            : inTune
                            ? 'In tune · ${cents.toStringAsFixed(1)} cents'
                            : '${cents < 0 ? 'Flat · tune up' : 'Sharp · tune down'} · ${cents.abs().toStringAsFixed(1)} cents',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Target ${midiName(target)} · ${midiToFrequency(target, a4: a4).toStringAsFixed(2)} Hz · A4 ${a4.toStringAsFixed(1)} Hz',
                      ),
                      if (pitch != null)
                        Text(
                          'Periodicity ${(pitch.periodicity * 100).toStringAsFixed(0)}% · signal ${(20 * math.log(pitch.rms) / math.ln10).toStringAsFixed(0)} dBFS',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      const SizedBox(height: 20),
                      GuitarStrings(
                        notes: notes,
                        highlighted: chromatic
                            ? null
                            : selectedString ??
                                  (pitch == null ? null : nearest),
                        inTune: inTune && !audio.holding,
                        onSelected: (index) => setState(() {
                          chromatic = false;
                          selectedString = index;
                        }),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        selectedString == null
                            ? 'AUTO ? Pluck one open string'
                            : 'MANUAL ? Tap Auto string to detect strings',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => active
                            ? ref.read(tunerProvider.notifier).stop()
                            : ref.read(tunerProvider.notifier).start(),
                        icon: Icon(active ? Icons.stop : Icons.mic),
                        label: Text(
                          audio.status == TunerStatus.requesting
                              ? 'Cancel microphone request'
                              : active
                              ? 'Stop tuner'
                              : 'Start tuner',
                        ),
                      ),
                      if (audio.status == TunerStatus.requesting)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Allow microphone access when your device asks.',
                          ),
                        ),
                      if (audio.message != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(audio.message!),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: tuning,
                decoration: const InputDecoration(labelText: 'Tuning'),
                items: [
                  for (final name in [...tuningPresets.keys, 'Custom'])
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: (value) => setState(() {
                  tuning = value!;
                  selectedString = null;
                  chromatic = false;
                }),
              ),
              if (tuning == 'Custom')
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: TextField(
                    controller: customInput,
                    decoration: InputDecoration(
                      labelText: 'Six strings, low to high',
                      helperText:
                          'Include octaves, e.g. D2 A2 D3 G3 A3 D4. Press Enter to apply.',
                      errorText: customError,
                      suffixIcon: IconButton(
                        tooltip: 'Apply custom tuning',
                        icon: const Icon(Icons.check),
                        onPressed: applyCustom,
                      ),
                    ),
                    onSubmitted: (_) => applyCustom(),
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Chromatic'),
                    selected: chromatic,
                    onSelected: (_) => setState(() {
                      chromatic = true;
                      selectedString = null;
                    }),
                  ),
                  ChoiceChip(
                    label: const Text('Auto string'),
                    selected: !chromatic && selectedString == null,
                    onSelected: (_) => setState(() {
                      chromatic = false;
                      selectedString = null;
                    }),
                  ),
                  for (var i = 0; i < notes.length; i++)
                    ChoiceChip(
                      label: Text('${6 - i} · ${midiName(notes[i])}'),
                      selected: !chromatic && selectedString == i,
                      onSelected: (_) => setState(() {
                        chromatic = false;
                        selectedString = i;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (audio.waveform.isNotEmpty)
                Semantics(
                  label: 'Live microphone waveform',
                  child: SizedBox(
                    height: 80,
                    child: CustomPaint(
                      painter: WaveformPainter(audio.waveform, color),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'For best results, play a single open string and mute the others. Periodicity measures signal repetition, not guaranteed pitch accuracy. Strong harmonics, background music and very quiet input can prevent a reliable reading. Calibration is in Settings.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  void applyCustom() {
    try {
      final values = customInput.text
          .trim()
          .split(RegExp(r'[\s,]+'))
          .map(parseNote)
          .toList();
      if (values.length != 6) {
        throw const FormatException('Enter exactly six notes.');
      }
      setState(() {
        custom = values;
        customError = null;
        selectedString = null;
        chromatic = false;
      });
    } on FormatException catch (error) {
      setState(() => customError = error.message);
    }
  }
}

class GuitarStrings extends StatelessWidget {
  const GuitarStrings({
    super.key,
    required this.notes,
    required this.highlighted,
    required this.inTune,
    required this.onSelected,
  });
  final List<int> notes;
  final int? highlighted;
  final bool inTune;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget peg(int index) {
      final selected = highlighted == index;
      return Semantics(
        selected: selected,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, 58),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            backgroundColor: selected
                ? (inTune ? scheme.primaryContainer : scheme.secondaryContainer)
                : scheme.surfaceContainerHighest,
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          onPressed: () => onSelected(index),
          child: Text(
            '${6 - index} · ${midiName(notes[index])}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    return SizedBox(
      height: 250 * MediaQuery.textScalerOf(context).scale(1),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [peg(2), peg(1), peg(0)],
            ),
          ),
          Expanded(
            child: CustomPaint(
              size: const Size(double.infinity, 250),
              painter: HeadstockPainter(scheme),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [peg(3), peg(4), peg(5)],
            ),
          ),
        ],
      ),
    );
  }
}

class HeadstockPainter extends CustomPainter {
  HeadstockPainter(this.scheme);
  final ColorScheme scheme;
  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(
      size.width * .12,
      8,
      size.width * .76,
      size.height - 16,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(28)),
      Paint()..color = scheme.surfaceContainerHighest,
    );
    for (var i = 0; i < 6; i++) {
      final x = size.width * (.3 + i * .08);
      canvas.drawLine(
        Offset(x, 30),
        Offset(x, size.height),
        Paint()
          ..color = scheme.outline.withValues(alpha: .6)
          ..strokeWidth = 2 - i * .2,
      );
    }
    canvas.drawLine(
      Offset(size.width * .2, size.height - 24),
      Offset(size.width * .8, size.height - 24),
      Paint()
        ..color = scheme.primary
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(HeadstockPainter old) => old.scheme != scheme;
}

class NeedlePainter extends CustomPainter {
  NeedlePainter(this.cents, this.active, this.color, this.foreground);
  final double cents;
  final bool active;
  final Color color, foreground;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    final paint = Paint()
      ..color = foreground.withValues(alpha: 0.3)
      ..strokeWidth = 2;
    for (var i = -5; i <= 5; i++) {
      final x = center + i * size.width * 0.085;
      canvas.drawLine(Offset(x, 55), Offset(x, i == 0 ? 20 : 40), paint);
    }
    if (active) {
      final x = center + cents / 50 * size.width * 0.425;
      canvas.drawLine(
        Offset(x, 15),
        Offset(x, 85),
        Paint()
          ..color = color
          ..strokeWidth = 4,
      );
      canvas.drawCircle(Offset(x, 85), 5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(NeedlePainter old) =>
      old.cents != cents ||
      old.active != active ||
      old.color != color ||
      old.foreground != foreground;
}

class WaveformPainter extends CustomPainter {
  WaveformPainter(this.samples, this.color);
  final List<double> samples;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (samples.length < 2) return;
    final path = Path();
    for (var i = 0; i < samples.length; i++) {
      final x = i / (samples.length - 1) * size.width,
          y = size.height / 2 - samples[i].clamp(-1.0, 1.0) * size.height / 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(WaveformPainter old) =>
      old.samples != samples || old.color != color;
}
