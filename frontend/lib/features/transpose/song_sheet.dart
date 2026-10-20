import 'package:flutter/material.dart';
import '../../core/chart_transform.dart';

/// Converts bracket anchors to aligned rows without guessing chords in lyrics.
List<({String chords, String lyrics})> songRows(
  String text,
  ChartLayout layout,
) {
  final lines = text.replaceAll('\r', '').split('\n');
  if (layout == ChartLayout.chordLines) {
    return [
      for (var i = 0; i < lines.length; i += 2)
        (chords: lines[i], lyrics: i + 1 < lines.length ? lines[i + 1] : ''),
    ];
  }
  return lines.map((line) {
    var chords = '', lyrics = '', cursor = 0;
    final matches = RegExp(r'\[([^\[\]]+)\]').allMatches(line).toList();
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      lyrics += line.substring(cursor, match.start);
      final anchor = lyrics.length > chords.length
          ? lyrics.length
          : chords.length;
      lyrics = lyrics.padRight(anchor);
      chords = chords.padRight(anchor) + match[1]!;
      cursor = match.end;
      final next = i + 1 < matches.length ? matches[i + 1].start : line.length;
      lyrics += line.substring(cursor, next);
      cursor = next;
      if (i + 1 < matches.length && lyrics.length <= chords.length) {
        lyrics = lyrics.padRight(chords.length + 1);
      }
    }
    lyrics += line.substring(cursor);
    return (chords: chords, lyrics: lyrics);
  }).toList();
}

class SongSheet extends StatelessWidget {
  const SongSheet({
    super.key,
    required this.title,
    required this.text,
    required this.layout,
    this.showChords = true,
    this.fontSize = 18,
  });
  final String title, text;
  final ChartLayout layout;
  final bool showChords;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 24),
            if (text.trim().isEmpty)
              const Text(
                'Your song will appear here. Add lyrics and place chords before the words they belong to.',
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final row in songRows(text, layout))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SelectableText.rich(
                          TextSpan(
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: fontSize,
                              height: 1.5,
                              color: colors.onSurface,
                            ),
                            children: [
                              if (showChords && row.chords.isNotEmpty)
                                TextSpan(
                                  text: '${row.chords}\n',
                                  style: TextStyle(
                                    color: colors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              TextSpan(
                                text: row.lyrics.isEmpty ? ' ' : row.lyrics,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
