import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'screens.dart';
import '../core/music_visuals.dart';

/// The audio modules are navigation previews until their processing exists.
/// Decorative motifs never represent captured audio or analysis results.
class WorkspaceTools extends StatelessWidget {
  const WorkspaceTools({super.key});

  @override
  Widget build(BuildContext context) => PageBody(
    title: 'Tools',
    subtitle: 'Instrumente inteligente pentru muzicieni',
    children: [
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900 ? 3 : 1;
          final scheme = Theme.of(context).colorScheme;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final tool in tools.where(
                (t) =>
                    ['/chords', '/harmonize', '/transcribe'].contains(t.path),
              ))
                SizedBox(
                  width: (constraints.maxWidth - (columns - 1) * 16) / columns,
                  child: FeaturePanel(
                    icon: tool.path == '/transcribe'
                        ? Icons.queue_music_rounded
                        : tool.icon,
                    accent: tool.path == '/harmonize'
                        ? scheme.tertiary
                        : tool.path == '/transcribe'
                        ? const Color(0xfff0b54b)
                        : scheme.primary,
                    title: tool.path == '/chords'
                        ? 'Live Chord Detector'
                        : tool.title,
                    description: switch (tool.path) {
                      '/chords' =>
                        'Explorează acordurile și descoperă muzica ta.',
                      '/harmonize' =>
                        'Descoperă noi direcții pentru progresiile tale.',
                      _ => 'De la idei audio la notație muzicală.',
                    },
                    footer: '',
                    motif: switch (tool.path) {
                      '/harmonize' => ToolMotif.harmony,
                      '/transcribe' => ToolMotif.staff,
                      _ => ToolMotif.waveform,
                    },
                    onTap: () => context.push(tool.path),
                  ),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      TextButton.icon(
        onPressed: () => context.push('/transpose'),
        icon: const Icon(Icons.swap_vert),
        label: const Text('Open existing Chord Transposer'),
      ),
      TextButton(
        onPressed: () => context.push('/dashboard'),
        child: const Text('Workspace dashboard'),
      ),
    ],
  );
}

enum ToolMotif { waveform, harmony, staff }

class FeaturePanel extends StatelessWidget {
  const FeaturePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.footer,
    required this.onTap,
    this.accent,
    this.motif = ToolMotif.waveform,
  });

  final IconData icon;
  final String title, description, footer;
  final VoidCallback onTap;
  final Color? accent;
  final ToolMotif motif;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = accent ?? theme.colorScheme.primary;
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .06),
            blurRadius: 22,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: color.withValues(alpha: .36)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  color.withValues(alpha: .07),
                  scheme.surfaceContainerLow,
                ),
                scheme.surface,
              ],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            center: const Alignment(-.35, -.5),
                            colors: [
                              color.withValues(alpha: .3),
                              color.withValues(alpha: .05),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: .07),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: motif == ToolMotif.waveform
                            ? AudioMark(size: 43, color: color)
                            : motif == ToolMotif.staff
                            ? SizedBox(
                                width: 46,
                                height: 58,
                                child: CustomPaint(
                                  painter: _ClefPainter(color),
                                ),
                              )
                            : Icon(
                                Icons.music_note_rounded,
                                size: 43,
                                color: color,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.4,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 27,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.onSurface.withValues(alpha: .04),
                        ),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 23,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ExcludeSemantics(
                    child: SizedBox(
                      height: 42,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _ToolMotifPainter(motif: motif, color: color),
                      ),
                    ),
                  ),
                  if (footer.isNotEmpty)
                    Text(footer, style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolMotifPainter extends CustomPainter {
  const _ToolMotifPainter({required this.motif, required this.color});
  final ToolMotif motif;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (motif == ToolMotif.harmony) {
      RibbonPainter(color).paint(canvas, size);
      return;
    }
    final paint = Paint()
      ..color = color.withValues(alpha: .75)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    if (motif == ToolMotif.waveform) {
      for (var i = 0; i < 95; i++) {
        final t = i / 94;
        final envelope = math.pow(math.sin(math.pi * t), 2).toDouble();
        final h = 1 + envelope * (3 + 14 * math.pow(math.sin(i * .57), 6));
        final x = t * size.width;
        canvas.drawLine(
          Offset(x, size.height / 2 - h),
          Offset(x, size.height / 2 + h),
          paint,
        );
        canvas.drawLine(
          Offset(x, size.height / 2 - h),
          Offset(x, size.height / 2 + h),
          Paint()
            ..color = color.withValues(alpha: .18)
            ..strokeWidth = 4
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
    } else {
      // Decorative staff, never a transcription result.
      for (var i = 0; i < 5; i++) {
        final y = 10.0 + i * 5;
        canvas.drawLine(
          Offset(2, y),
          Offset(size.width - 3, y),
          Paint()
            ..shader = LinearGradient(
              colors: [
                color.withValues(alpha: .05),
                color.withValues(alpha: .5),
                color.withValues(alpha: .05),
              ],
            ).createShader(Offset.zero & size)
            ..strokeWidth = .7,
        );
      }
      for (var i = 0; i < 9; i++) {
        final x = size.width * (.16 + i * .09), y = 27.0 - (i % 3) * 5;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 7, height: 4.5),
          paint,
        );
        canvas.drawLine(
          Offset(x + 3, y),
          Offset(x + 3, y - 17),
          paint..strokeWidth = 1,
        );
        if (i.isEven) {
          canvas.drawLine(
            Offset(x + 3, y - 17),
            Offset(x + size.width * .09 + 3, y - 19),
            paint..strokeWidth = 2,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_ToolMotifPainter old) =>
      old.color != color || old.motif != motif;
}

class _ClefPainter extends CustomPainter {
  const _ClefPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 46, size.height / 58);
    final path = Path()
      ..moveTo(25, 53)
      ..cubicTo(37, 60, 35, 43, 26, 24)
      ..cubicTo(16, 3, 31, -2, 29, 10)
      ..cubicTo(28, 20, 5, 29, 14, 40)
      ..cubicTo(22, 50, 39, 39, 29, 30)
      ..cubicTo(22, 24, 14, 34, 22, 38);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(24, 53), 2.6, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClefPainter old) => old.color != color;
}

class AnalysisModulePreview extends StatelessWidget {
  const AnalysisModulePreview({super.key, required this.tool});
  final Tool tool;

  @override
  Widget build(BuildContext context) => PageBody(
    title: tool.path == '/chords' ? 'Live Chord Detector' : tool.title,
    subtitle: 'Interface preview · processing is not available yet.',
    children: [
      const FeatureStatus(
        title: 'Processing unavailable',
        child: Text(
          'No microphone is opened by this module and no analysis results are generated.',
        ),
      ),
      if (tool.path == '/chords') ...[
        const FeatureStatus(
          step: '1',
          title: 'Audio input',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Live capture and file analysis are planned.'),
              SizedBox(height: 16),
              FilledButton(
                onPressed: null,
                child: Text('Start chord detection'),
              ),
            ],
          ),
        ),
        const FeatureStatus(
          step: '2',
          title: 'Chord timeline',
          child: Text(
            'No events · confidence, alternatives and correction controls will appear with genuine analysis.',
          ),
        ),
      ] else ...[
        const FeatureStatus(
          step: '1',
          title: 'Source progression',
          child: TextField(
            enabled: false,
            decoration: InputDecoration(
              labelText: 'Chord progression',
              helperText: 'Harmonization input is unavailable.',
            ),
          ),
        ),
        const FeatureStatus(
          step: '2',
          title: 'Musical settings',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Style · intensity · playing difficulty · melody constraints',
              ),
              SizedBox(height: 16),
              FilledButton(onPressed: null, child: Text('Generate harmony')),
            ],
          ),
        ),
        const FeatureStatus(
          step: '3',
          title: 'Suggestions',
          child: Text(
            'No suggestions · individual accept/reject, explanations and revisions are planned.',
          ),
        ),
      ],
      TextButton(
        onPressed: () => context.push('/transpose'),
        child: const Text('Use the working Chord Transposer'),
      ),
    ],
  );
}

class TranscriptionPreview extends StatefulWidget {
  const TranscriptionPreview({super.key});
  @override
  State<TranscriptionPreview> createState() => _TranscriptionPreviewState();
}

class _TranscriptionPreviewState extends State<TranscriptionPreview> {
  String instrument = 'Acoustic guitar';
  bool sample = false;

  @override
  Widget build(BuildContext context) => PageBody(
    title: 'Audio to Sheet Music',
    subtitle: 'Interface preview · no transcription engine is connected.',
    children: [
      FeatureStatus(
        step: '1',
        title: 'Record / Upload',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.mic_outlined),
                  label: const Text('Record audio'),
                ),
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Upload audio'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _EmptyAudioPlayer(),
            const SizedBox(height: 8),
            const Text(
              'Recording and file analysis are unavailable in this preview.',
            ),
          ],
        ),
      ),
      FeatureStatus(
        step: '2',
        title: 'Analysis settings',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: instrument,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Instrument'),
              items: [
                for (final value in [
                  'Acoustic guitar',
                  'Piano',
                  'Voice',
                  'Bass',
                ])
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: (value) => setState(() => instrument = value!),
            ),
            const SizedBox(height: 16),
            const Text('Target: isolated melody'),
            const SizedBox(height: 8),
            const Text('Automatic key, tempo and meter estimates are planned.'),
            const SizedBox(height: 16),
            const FilledButton(onPressed: null, child: Text('Analyze audio')),
          ],
        ),
      ),
      const FeatureStatus(
        step: '3',
        title: 'Processing status',
        child: Text(
          'Unavailable · no job started; no audio captured or uploaded.',
        ),
      ),
      FeatureStatus(
        step: '4',
        title: 'Sheet music',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('Key: unknown')),
                Chip(label: Text('BPM: unknown')),
                Chip(label: Text('Meter: unknown')),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show illustrative sample score'),
              value: sample,
              onChanged: (value) => setState(() => sample = value),
            ),
            if (sample) ...[
              Text('Exemplu', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(
                'SAMPLE ONLY · original demonstration, not a transcription',
              ),
              const SizedBox(height: 16),
              Semantics(
                label:
                    'Illustrative treble staff. Two measures of quarter notes: C D E F, G A B C. Not an audio result.',
                child: const SingleChildScrollView(
                  key: ValueKey('sample-score-scroll'),
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    key: ValueKey('sample-score-canvas'),
                    width: 640,
                    height: 156,
                    child: CustomPaint(painter: SampleStaff()),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sample key: C major · Tempo: 72 BPM · Time signature: 4/4',
              ),
            ] else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('No score · import and analysis are unavailable.'),
              ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(onPressed: null, child: Text('Export PDF')),
                OutlinedButton(onPressed: null, child: Text('Export MusicXML')),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Exports require a real score and verified notation renderer.',
            ),
          ],
        ),
      ),
    ],
  );
}

class _EmptyAudioPlayer extends StatelessWidget {
  const _EmptyAudioPlayer();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const IconButton(
          tooltip: 'Playback unavailable',
          onPressed: null,
          icon: Icon(Icons.play_arrow_rounded),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Divider(color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 8),
              Text(
                'Waveform · no audio loaded',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class FeatureStatus extends StatelessWidget {
  const FeatureStatus({
    super.key,
    required this.title,
    required this.child,
    this.step,
  });
  final String title;
  final Widget child;
  final String? step;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (step != null) ...[
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .1),
                  ),
                  child: Text(
                    step!,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

/// Fixed original notation, only shown behind an explicit sample switch.
/// This painter is not a score renderer or a transcription result.
class SampleStaff extends CustomPainter {
  const SampleStaff();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xfff2f6f6),
    );
    final ink = Paint()
      ..color = const Color(0xff15252d)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 5; i++) {
      canvas.drawLine(Offset(24, 50 + i * 12), Offset(616, 50 + i * 12), ink);
    }
    for (final x in [114.0, 358.0, 610.0]) {
      canvas.drawLine(Offset(x, 50), Offset(x, 98), ink);
    }
    final clef = Path()
      ..moveTo(53, 119)
      ..cubicTo(37, 113, 41, 101, 51, 107)
      ..cubicTo(63, 116, 63, 101, 59, 84)
      ..lineTo(50, 37)
      ..cubicTo(43, 11, 68, 21, 58, 42)
      ..cubicTo(52, 55, 30, 65, 37, 85)
      ..cubicTo(45, 103, 73, 98, 70, 81)
      ..cubicTo(67, 66, 47, 71, 50, 84)
      ..cubicTo(52, 89, 57, 90, 61, 88);
    canvas.drawPath(
      clef,
      Paint()
        ..color = const Color(0xff15252d)
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke,
    );
    void text(String value, Offset offset, double fontSize) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: const Color(0xff15252d),
            fontFamily: 'Roboto',
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, offset);
      painter.dispose();
    }

    text('4', const Offset(83, 48), 23);
    text('4', const Offset(83, 73), 23);
    for (var i = 0; i < 8; i++) {
      final x = i < 4 ? 146.0 + i * 56 : 390.0 + (i - 4) * 56;
      final y = 110.0 - i * 6;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 13, height: 9),
        ink,
      );
      if (i == 0) canvas.drawLine(Offset(x - 10, y), Offset(x + 10, y), ink);
      final up = i < 6;
      final stemX = x + (up ? 6 : -6);
      canvas.drawLine(
        Offset(stemX, y),
        Offset(stemX, y + (up ? -34 : 34)),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(SampleStaff oldDelegate) => false;
}
