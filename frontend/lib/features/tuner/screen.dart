import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design.dart';
import '../../core/music_visuals.dart';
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
  int? selectedString;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
    final notes = tuningPresets['Standard']!;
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
    final target = notes[selectedString ?? nearest];
    final cents = midi == null ? null : (midi - target) * 100;
    final inTune = cents != null && cents.abs() <= 5 && !audio.holding;
    final active =
        audio.status == TunerStatus.listening ||
        audio.status == TunerStatus.requesting;
    final color = pitch == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : inTune
        ? Design.accent
        : cents!.abs() <= 25
        ? Design.warning
        : Design.error;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? Colors.transparent : Theme.of(context).colorScheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final message =
              audio.message ??
              (audio.status == TunerStatus.requesting
                  ? 'Allow microphone access when your device asks.'
                  : null);
          final messagePainter = TextPainter(
            text: TextSpan(
              text: message ?? '',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: math.min(400, constraints.maxWidth - 40));
          final messageHeight = message == null
              ? 0.0
              : messagePainter.height + 12;
          messagePainter.dispose();
          // Allocate the available viewport to the visuals rather than packing
          // fixed-height sections at the top. Scroll only for accessibility or
          // unusually short windows, never by clipping essential controls.
          final contentHeight = math.max(
            constraints.maxHeight,
            480 + (scale - 1) * 1000 + messageHeight,
          );
          final gap = (contentHeight * .018).clamp(8.0, 18.0);
          return SingleChildScrollView(
            child: SizedBox(
              height: contentHeight,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Guitar Tuner',
                          textAlign: TextAlign.center,
                          style: Theme.of(
                            context,
                          ).textTheme.headlineMedium?.copyWith(fontSize: 27),
                        ),
                        SizedBox(height: gap),
                        Expanded(
                          flex: 5,
                          child: Builder(
                            builder: (context) {
                              final dial = TweenAnimationBuilder<double>(
                                tween: Tween(
                                  end: cents?.clamp(-50.0, 50.0) ?? 0,
                                ),
                                duration: const Duration(milliseconds: 180),
                                builder: (context, value, _) => Semantics(
                                  label: audio.status == TunerStatus.requesting
                                      ? 'Requesting microphone permission'
                                      : pitch == null
                                      ? active
                                            ? 'Listening for a note'
                                            : 'Tuner idle'
                                      : audio.holding
                                      ? 'Last reading, not a live measurement'
                                      : inTune
                                      ? 'In tune'
                                      : cents! < 0
                                      ? 'Flat'
                                      : 'Sharp',
                                  child: CustomPaint(
                                    painter: NeedlePainter(
                                      value,
                                      cents != null,
                                      color,
                                      Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              );
                              final reading = Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Semantics(
                                    liveRegion: true,
                                    label: 'Detected note',
                                    child: Text(
                                      pitch == null
                                          ? '—'
                                          : midiName(midi!.round()),
                                      style: TextStyle(
                                        fontSize: 56,
                                        height: 1,
                                        fontWeight: FontWeight.w700,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                  if (pitch != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      '${pitch.frequency.toStringAsFixed(2)} Hz',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        '${cents!.toStringAsFixed(1)} cents \u00b7 ${audio.holding
                                            ? 'Last reading'
                                            : inTune
                                            ? 'Tuned'
                                            : cents < 0
                                            ? 'Flat'
                                            : 'Sharp'}',
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: color),
                                      ),
                                    ),
                                  ],
                                ],
                              );
                              // Large text uses more vertical space and scrolls;
                              // never paint scale markings underneath the note.
                              if (scale > 1.2) {
                                return Column(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: dial,
                                      ),
                                    ),
                                    reading,
                                  ],
                                );
                              }
                              return Stack(
                                children: [
                                  Positioned.fill(child: dial),
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: reading,
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        SizedBox(height: gap),
                        Expanded(
                          flex: 6,
                          child: LayoutBuilder(
                            builder: (context, headstock) => GuitarStrings(
                              height: headstock.maxHeight,
                              notes: notes,
                              highlighted:
                                  selectedString ??
                                  (pitch == null ? null : nearest),
                              inTune: inTune && !audio.holding,
                              onSelected: (index) =>
                                  setState(() => selectedString = index),
                            ),
                          ),
                        ),
                        SizedBox(height: gap),
                        Center(
                          child: SizedBox(
                            width: 280,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(32),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xff60f1d6),
                                    Color(0xff00d4b9),
                                    Color(0xff00ad9d),
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(
                                    0xff83ffee,
                                  ).withValues(alpha: .6),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Design.accent.withValues(alpha: .19),
                                    blurRadius: 22,
                                    spreadRadius: -4,
                                  ),
                                ],
                              ),
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: const Color(0xff03251f),
                                  textStyle: const TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: () => active
                                    ? ref.read(tunerProvider.notifier).stop()
                                    : ref.read(tunerProvider.notifier).start(),
                                icon: Icon(active ? Icons.stop : Icons.mic),
                                label: Text(
                                  audio.status == TunerStatus.requesting
                                      ? 'Cancel microphone request'
                                      : active
                                      ? 'Stop Tuner'
                                      : 'Start Tuner',
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: gap * .6),
                        Center(
                          child: ChoiceChip(
                            avatar: const Icon(Icons.gps_fixed, size: 18),
                            label: const Text('Auto String'),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surface.withValues(alpha: .5),
                            selectedColor: Design.accent.withValues(alpha: .06),
                            side: BorderSide(
                              color: Design.accent.withValues(alpha: .5),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 6,
                            ),
                            selected: selectedString == null,
                            onSelected: (_) =>
                                setState(() => selectedString = null),
                          ),
                        ),
                        if (message != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(message, textAlign: TextAlign.center),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class FlatSymbolPainter extends CustomPainter {
  const FlatSymbolPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(4, 2)
      ..lineTo(4, 27)
      ..cubicTo(21, 18, 16, 10, 4, 17);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(FlatSymbolPainter oldDelegate) =>
      color != oldDelegate.color;
}

/// Shared vertical anchors keep labels, connectors and string paths aligned.
abstract final class HeadstockLayout {
  // Low-to-high E2 A2 D3 G3 B3 E4. Bass strings are on the left,
  // with low E closest to the nut; treble strings mirror on the right.
  static const stringRows = [.72, .43, .14, .14, .43, .72];
}

class GuitarStrings extends StatelessWidget {
  const GuitarStrings({
    super.key,
    required this.notes,
    required this.highlighted,
    required this.inTune,
    required this.onSelected,
    this.height = 290,
  });
  final double height;
  final List<int> notes;
  final int? highlighted;
  final bool inTune;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const green = Design.accent;
    final labelSize = math.max(48.0, math.min(56.0, height * .25));
    Widget peg(int index) {
      final selected = highlighted == index;
      return Semantics(
        key: ValueKey('tuner-string-$index'),
        selected: selected,
        label: 'String ${6 - index}, ${midiName(notes[index])}',
        child: SizedBox(
          width: labelSize,
          height: labelSize,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: const CircleBorder(),
                    foregroundColor: selected ? green : scheme.onSurfaceVariant,
                    backgroundColor: selected
                        ? green.withValues(alpha: .10)
                        : scheme.surface,
                    side: BorderSide(
                      color: selected
                          ? green
                          : scheme.outline.withValues(alpha: .4),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  onPressed: () => onSelected(index),
                  child: Text(
                    midiName(notes[index]).replaceAll(RegExp(r'-?\d+$'), ''),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              if (selected && inTune)
                const Positioned(
                  right: -2,
                  top: -2,
                  child: Icon(Icons.check_circle, color: green, size: 21),
                ),
            ],
          ),
        ),
      );
    }

    Widget labels(List<int> indices) => Stack(
      children: [
        for (final index in indices)
          Positioned(
            top: height * HeadstockLayout.stringRows[index] - labelSize / 2,
            left: 0,
            right: 0,
            child: Center(child: peg(index)),
          ),
      ],
    );
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(child: labels([2, 1, 0])),
          Expanded(
            flex: 3,
            child: CustomPaint(
              size: const Size(double.infinity, 290),
              painter: HeadstockPainter(scheme),
            ),
          ),
          Expanded(child: labels([3, 4, 5])),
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
    final w = size.width, h = size.height;
    final body = Path()
      ..moveTo(w * .25, h * .08)
      ..cubicTo(w * .4, h * .07, w * .4, 0, w * .5, h * .015)
      ..cubicTo(w * .6, 0, w * .62, h * .07, w * .75, h * .08)
      ..lineTo(w * .71, h * .66)
      ..lineTo(w * .65, h * .77)
      ..lineTo(w * .65, h)
      ..lineTo(w * .35, h)
      ..lineTo(w * .35, h * .77)
      ..lineTo(w * .29, h * .66)
      ..close();
    canvas.drawShadow(body, Colors.black, 12, false);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xff090b0e),
            Color(0xff242932),
            Color(0xff0c0e12),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xff343941)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final steel = LinearGradient(
      colors: const [
        Color(0xff4b5053),
        Color(0xfff6f5e8),
        Color(0xff777e82),
        Color(0xffe4e5dd),
      ],
      stops: const [0, .35, .55, 1],
    );
    // Fine wood grain, restrained binding and a small inlaid audio mark.
    canvas.save();
    canvas.clipPath(body);
    for (var i = 0; i < 27; i++) {
      final x = w * (.27 + i * .018);
      final grain = Path()
        ..moveTo(x, 0)
        ..cubicTo(x - 4, h * .28, x + 5, h * .62, x - 2, h);
      canvas.drawPath(
        grain,
        Paint()
          ..color = const Color(
            0xffb3a487,
          ).withValues(alpha: i % 4 == 0 ? .12 : .035)
          ..style = PaintingStyle.stroke
          ..strokeWidth = i % 4 == 0 ? 1 : .5,
      );
    }
    canvas.restore();
    canvas.drawPath(
      body,
      Paint()
        ..color = Design.accent.withValues(alpha: .12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.save();
    canvas.translate(w * .44, h * .15);
    AudioMarkPainter(
      Design.accent.withValues(alpha: .7),
    ).paint(canvas, Size(w * .12, h * .10));
    canvas.restore();
    // Minimal grey connectors terminate at the same anchors as each string.
    for (var i = 0; i < 6; i++) {
      final left = i < 3;
      final y = h * HeadstockLayout.stringRows[i];
      canvas.drawLine(
        Offset(left ? 0 : w, y),
        Offset(w * (left ? .34 : .66), y),
        Paint()
          ..color = scheme.onSurfaceVariant.withValues(alpha: .55)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
    // Silver post centers, with the same attachment coordinates as connectors.
    for (var i = 0; i < 6; i++) {
      final center = Offset(
        w * (i < 3 ? .34 : .66),
        h * HeadstockLayout.stringRows[i],
      );
      final r = (w * .033).clamp(3.0, 7.0);
      canvas.drawCircle(
        center,
        r + 1.5,
        Paint()..color = const Color(0xff090d0e),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.4),
            colors: const [
              Color(0xffc8d1d0),
              Color(0xff59676b),
              Color(0xff242e32),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
      canvas.drawCircle(
        center,
        r * .48,
        Paint()..color = const Color(0xff111b1f),
      );
    }
    // Six strings fan from the tuning posts to the nut, then down the neck.
    for (var i = 0; i < 6; i++) {
      final left = i < 3;
      final postX = w * (left ? .34 : .66);
      final postY = h * HeadstockLayout.stringRows[i];
      final endX = w * (.38 + i * .048);
      final path = Path()
        ..moveTo(postX, postY)
        ..lineTo(endX, h * .79)
        ..lineTo(endX, h);
      canvas.drawPath(
        path,
        Paint()
          ..color = scheme.onSurfaceVariant.withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 - i * .2,
      );
    }
    final nut = Rect.fromLTWH(w * .34, h * .78, w * .32, 5);
    canvas.drawRect(nut, Paint()..shader = steel.createShader(nut));
    for (final y in [.88, .98]) {
      canvas.drawLine(
        Offset(w * .35, h * y),
        Offset(w * .65, h * y),
        Paint()
          ..color = const Color(0xff777c7d)
          ..strokeWidth = 2,
      );
    }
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
    final radius = math.max(1.0, math.min(size.width * .43, size.height - 55));
    final origin = Offset(size.width / 2, size.height - 25);
    final bounds = Rect.fromCircle(center: origin, radius: radius);
    // Controlled illumination belongs to the dial; it never indicates a pitch.
    canvas.drawCircle(
      origin.translate(0, -radius * .45),
      radius * .85,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Design.accent.withValues(alpha: .09),
                Design.accent.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(
                center: origin.translate(0, -radius * .45),
                radius: radius * .85,
              ),
            ),
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    for (var i = 0; i < 100; i++) {
      final deviation = (-50 + i).abs();
      final color = deviation <= 5
          ? Design.accent
          : deviation < 25
          ? Color.lerp(Design.accent, Design.warning, (deviation - 5) / 20)!
          : Color.lerp(Design.warning, Design.error, (deviation - 25) / 25)!;
      final angle = math.pi + i / 100 * math.pi;
      canvas.drawArc(
        bounds,
        angle,
        math.pi / 100 * .88,
        false,
        base..color = color.withValues(alpha: .92),
      );
      canvas.drawArc(
        bounds,
        angle,
        math.pi / 100,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..color = color.withValues(alpha: .11)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    for (var i = 0; i <= 50; i++) {
      final angle = math.pi + i / 50 * math.pi;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final tickCents = -50 + i * 2;
      final tickColor = tickCents.abs() <= 6
          ? Design.accent
          : tickCents.abs() <= 24
          ? Design.warning
          : Design.error;
      canvas.drawLine(
        origin + direction * (radius - 7),
        origin + direction * (radius - (i % 5 == 0 ? 22 : 14)),
        Paint()
          ..color = tickColor.withValues(alpha: .65)
          ..strokeWidth = i % 5 == 0 ? 1.3 : .7,
      );
    }
    void label(
      String value,
      Offset center, {
      double fontSize = 11,
      Color? color,
    }) {
      final text = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: color ?? foreground.withValues(alpha: .8),
            fontFamily: 'Roboto',
            fontSize: fontSize,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
      text.dispose();
    }

    for (var i = 0; i <= 10; i++) {
      final value = -50 + i * 10, angle = math.pi + i / 10 * math.pi;
      label(
        value > 0 ? '+$value' : '$value',
        origin + Offset(math.cos(angle), math.sin(angle)) * (radius + 18),
        color: value == 0 ? Design.accent : null,
      );
    }
    canvas.save();
    canvas.translate(12, size.height - 29);
    FlatSymbolPainter(
      foreground.withValues(alpha: .8),
    ).paint(canvas, const Size(20, 30));
    canvas.restore();
    label('#', Offset(size.width - 17, size.height - 9), fontSize: 24);
    if (active) {
      final angle = math.pi + (cents.clamp(-50, 50) + 50) / 100 * math.pi;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final tip = origin + direction * (radius + 6),
          tail = origin + direction * math.max(12, radius - 36);
      canvas.drawLine(
        tail,
        tip,
        Paint()
          ..color = color.withValues(alpha: .5)
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawLine(
        tail,
        tip,
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        tail,
        tip,
        Paint()
          ..color = Colors.white.withValues(alpha: .8)
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round,
      );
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
