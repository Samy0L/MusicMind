import 'dart:convert';
import 'chart_history.dart';
import 'chart_transform.dart';

enum ChartExportFormat { text, chordPro, backup }

class ChartExport {
  const ChartExport(this.filename, this.mime, this.content);
  final String filename, mime, content;
}

ChartExport createChartExport(
  String title,
  String text,
  ChartOptions options,
  ChartExportFormat format, {
  ChartHistory? history,
}) {
  final safeTitle = title.replaceAll(RegExp(r'[\r\n{}]'), ' ').trim();
  final filename = safeTitle.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  final base = filename.isEmpty
      ? 'musicmind_chart'
      : filename.substring(0, filename.length.clamp(0, 80));
  if (format == ChartExportFormat.backup) {
    final saved = history ?? ChartHistory.first(text, options);
    return ChartExport(
      '$base.json',
      'application/json',
      const JsonEncoder.withIndent('  ').convert({
        'format': 'musicmind.chart.v1',
        'title': safeTitle,
        'history': saved.toJson(),
        'draft': {'text': text, 'options': options.toJson()},
      }),
    );
  }
  final transformed = options.transform(text);
  final label = options.output == PitchConvention.written
      ? 'written (${options.instrument.label})'
      : 'concert';
  final header =
      '$safeTitle\nKey: ${options.outputKey.tonic} ${options.mode.name}; $label; ${options.notation.name}\n';
  if (format == ChartExportFormat.text) {
    return ChartExport('$base.txt', 'text/plain', '$header\n$transformed');
  }
  // ChordPro carries actual chord symbols; Roman/Nashville remain text exports.
  final symbols = options.transform(text, display: ChartNotation.symbols);
  if (symbols.contains('{') || symbols.contains('}')) {
    throw const FormatException(
      'ChordPro export reserves braces for directives. Use text export for lyrics containing braces.',
    );
  }
  final inline = options.layout == ChartLayout.inline
      ? _chordOnlyToInline(symbols)
      : _linesToInline(symbols);
  return ChartExport(
    '$base.cho',
    'text/plain',
    '{title: $safeTitle}\n{key: ${options.outputKey.tonic}${options.mode.name == 'minor' ? 'm' : ''}}\n{comment: $label}\n$inline',
  );
}

String _chordOnlyToInline(String value) => value.contains('[')
    ? value
    : value.replaceAllMapped(RegExp(r'[^\s|]+'), (m) => '[${m[0]}]');
String _linesToInline(String value) {
  final lines = value.split('\n');
  final result = <String>[];
  for (var i = 0; i < lines.length; i += 2) {
    final chords = lines[i].replaceAll('\r', '');
    var lyrics = i + 1 < lines.length ? lines[i + 1].replaceAll('\r', '') : '';
    for (final match in RegExp(
      r'[^\s|]+|\|',
    ).allMatches(chords).toList().reversed) {
      lyrics = lyrics.padRight(match.start);
      final token = match[0] == '|' ? '|' : '[${match[0]}]';
      lyrics =
          lyrics.substring(0, match.start) +
          token +
          lyrics.substring(match.start);
    }
    result.add(lyrics);
  }
  return result.join('\n');
}

({String title, ChartHistory history, String text, ChartOptions options})
parseChartBackup(String value) {
  if (utf8.encode(value).length > 2000000) {
    throw const FormatException('Backup exceeds 2 MB.');
  }
  try {
    final json = jsonDecode(value) as Map<String, dynamic>;
    if (json['format'] != 'musicmind.chart.v1') {
      throw const FormatException('Unsupported backup format.');
    }
    final title = json['title'] as String;
    if (title.trim().isEmpty || title.length > 120) {
      throw const FormatException('Invalid backup title.');
    }
    final history = ChartHistory.fromJson(
      json['history'] as Map<String, dynamic>,
    );
    for (final r in history.revisions) {
      r.options.transform(r.text);
    }
    final draft = json['draft'] as Map<String, dynamic>;
    final text = draft['text'] as String;
    final options = ChartOptions.fromJson(
      draft['options'] as Map<String, dynamic>,
    );
    options.transform(text);
    return (title: title, history: history, text: text, options: options);
  } catch (_) {
    throw const FormatException(
      'Invalid or unsupported MusicMind chart backup.',
    );
  }
}
