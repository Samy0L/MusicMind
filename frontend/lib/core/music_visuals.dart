import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'design.dart';

/// Static musical ornament: never a visualization of captured/processed audio.
class MusicAtmosphere extends StatelessWidget {
  const MusicAtmosphere({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: AtmospherePainter(
              Theme.of(context).brightness == Brightness.dark,
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

class AtmospherePainter extends CustomPainter {
  const AtmospherePainter(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    if (!dark) return;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(.5, -.2),
          radius: 1,
          colors: [Color(0xff06272b), Color(0xff060e13), Design.background],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    canvas.save();
    canvas.translate(0, size.height * .79);
    RibbonPainter(
      Design.accent,
      opacity: .28,
    ).paint(canvas, Size(size.width, size.height * .18));
    canvas.restore();
  }

  @override
  bool shouldRepaint(AtmospherePainter old) => old.dark != dark;
}

class RibbonPainter extends CustomPainter {
  const RibbonPainter(this.color, {this.opacity = 1});
  final Color color;
  final double opacity;
  @override
  void paint(Canvas canvas, Size size) {
    for (var line = 0; line < 22; line++) {
      final path = Path();
      for (var i = 0; i <= 120; i++) {
        final t = i / 120;
        final envelope = math.sin(t * math.pi);
        final y =
            size.height *
                (.52 + .29 * math.sin(t * math.pi * 2.5 + line * .055)) +
            (line - 11) * size.height * .012 * envelope;
        i == 0 ? path.moveTo(0, y) : path.lineTo(t * size.width, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = line == 11 ? 1.2 : .55
          ..shader = LinearGradient(
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: opacity * (line == 11 ? .9 : .24)),
              color.withValues(alpha: 0),
            ],
          ).createShader(Offset.zero & size),
      );
      if (line == 11) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: .18 * opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(RibbonPainter old) =>
      old.color != color || old.opacity != opacity;
}

class AudioMark extends StatelessWidget {
  const AudioMark({super.key, this.color = Design.accent, this.size = 32});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: AudioMarkPainter(color),
    ),
  );
}

class AudioMarkPainter extends CustomPainter {
  const AudioMarkPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    const bars = [.12, .35, .72, 1.0, .55, .28, .08];
    for (var i = 0; i < bars.length; i++) {
      final x = size.width * (i + .5) / bars.length;
      canvas.drawLine(
        Offset(x, size.height * (.5 - bars[i] * .45)),
        Offset(x, size.height * (.5 + bars[i] * .45)),
        Paint()
          ..color = color
          ..strokeWidth = size.width * .065
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(AudioMarkPainter old) => old.color != color;
}

/// A native painted guitar silhouette for the songbook masthead.
class SongbookGuitarPainter extends CustomPainter {
  const SongbookGuitarPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width * .65, size.height * .6);
    canvas.rotate(-.38);
    final body = Path()
      ..moveTo(-38, -25)
      ..cubicTo(-88, -61, -101, 22, -60, 44)
      ..cubicTo(-12, 72, 4, 31, -11, 3)
      ..cubicTo(-23, -9, -11, -21, -38, -25)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xff302a25), Color(0xff986b3a), Color(0xff211d1a)],
        ).createShader(const Rect.fromLTWH(-100, -50, 110, 110)),
    );
    canvas.drawCircle(
      const Offset(-46, 8),
      17,
      Paint()..color = const Color(0xff070f13),
    );
    canvas.drawCircle(
      const Offset(-46, 8),
      19,
      Paint()
        ..color = const Color(0xffa27b4c)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final neck = Rect.fromLTWH(-35, -11, size.width * .75, 28);
    canvas.drawRect(neck, Paint()..color = const Color(0xff1b2022));
    for (var i = 0; i < 12; i++) {
      final x = -15.0 + i * 17;
      canvas.drawLine(
        Offset(x, -11),
        Offset(x, 17),
        Paint()
          ..color = const Color(0xff8c8273)
          ..strokeWidth = 1,
      );
    }
    for (var i = 0; i < 6; i++) {
      final y = -8.0 + i * 4.5;
      canvas.drawLine(
        Offset(-76, y),
        Offset(size.width * .8, y),
        Paint()
          ..color = const Color(0xffc2ac86).withValues(alpha: .6)
          ..strokeWidth = .65,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SongbookGuitarPainter old) => false;
}
