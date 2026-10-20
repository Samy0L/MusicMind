import 'dart:typed_data';
import 'theory.dart';

const maxPhotoBytes = 12 * 1024 * 1024;

class PhotoWord {
  const PhotoWord(this.text, this.left, this.top, this.width, this.height);
  final String text;
  final double left, top, width, height;
  factory PhotoWord.fromJson(Map<String, dynamic> value) => PhotoWord(
    value['text'] as String,
    (value['left'] as num).toDouble(),
    (value['top'] as num).toDouble(),
    (value['width'] as num).toDouble(),
    (value['height'] as num).toDouble(),
  );
}

class PhotoScan {
  const PhotoScan({
    required this.bytes,
    required this.rawText,
    required this.words,
    required this.engine,
  });
  final Uint8List bytes;
  final String rawText, engine;
  final List<PhotoWord> words;
  String get chart => photoWordsToChart(words);
}

/// An uncertain geometry-based proposal, never a substitute for reviewing OCR.
String photoWordsToChart(List<PhotoWord> words) {
  if (words.length > 6000) {
    throw const FormatException(
      'Too much text in this photo. Crop it to one song.',
    );
  }
  final sorted = words.where((w) => w.text.trim().isNotEmpty).toList()
    ..sort((a, b) => (a.top + a.height / 2).compareTo(b.top + b.height / 2));
  final rows = <List<PhotoWord>>[];
  for (final word in sorted) {
    if (![
          word.left,
          word.top,
          word.width,
          word.height,
        ].every((v) => v.isFinite) ||
        word.width <= 0 ||
        word.height <= 0) {
      throw const FormatException(
        'Invalid text positions from image recognition.',
      );
    }
    if (rows.isEmpty ||
        ((rows.last.first.top + rows.last.first.height / 2) -
                    (word.top + word.height / 2))
                .abs() >
            word.height * .6) {
      rows.add([word]);
    } else {
      rows.last.add(word);
    }
  }
  for (final row in rows) {
    row.sort((a, b) => a.left.compareTo(b.left));
  }
  bool chordRow(List<PhotoWord> row) => row.every((w) {
    if (w.text == '|' || w.text == 'N.C.') return true;
    try {
      ChordSymbol.parse(w.text);
      return true;
    } on FormatException {
      return false;
    }
  });
  String lyricLine(List<PhotoWord> row, List<PhotoWord> chords) {
    final line = row.map((w) => w.text).join(' ');
    final inserts = <int, List<String>>{};
    for (final chord in chords) {
      if (chord.text == '|') continue;
      var offset = 0;
      var anchor = line.length;
      for (final word in row) {
        if (chord.left <= word.left + word.width) {
          final fraction = ((chord.left - word.left) / word.width).clamp(
            0.0,
            1.0,
          );
          anchor = offset + (fraction * word.text.length).round();
          // Avoid splitting UTF-16 surrogate pairs.
          if (anchor > 0 &&
              anchor < line.length &&
              line.codeUnitAt(anchor) >= 0xDC00 &&
              line.codeUnitAt(anchor) <= 0xDFFF) {
            anchor--;
          }
          break;
        }
        offset += word.text.length + 1;
      }
      inserts.putIfAbsent(anchor, () => []).add('[${chord.text}]');
    }
    var result = line;
    for (final position
        in inserts.keys.toList()..sort((a, b) => b.compareTo(a))) {
      result = result.replaceRange(
        position,
        position,
        inserts[position]!.join(),
      );
    }
    return result;
  }

  final output = <String>[];
  for (var i = 0; i < rows.length; i++) {
    final row = rows[i];
    if (chordRow(row)) {
      if (i + 1 < rows.length &&
          !chordRow(rows[i + 1]) &&
          rows[i + 1].first.top - row.first.top < row.first.height * 4) {
        output.add(lyricLine(rows[++i], row));
      } else {
        output.add(
          row.map((w) => w.text == '|' ? '|' : '[${w.text}]').join(' '),
        );
      }
    } else {
      output.add(row.map((w) => w.text).join(' '));
    }
  }
  final chart = output.join('\n');
  if (chart.length > 20000) {
    throw const FormatException(
      'Recognized text exceeds the 20,000 character song limit.',
    );
  }
  return chart;
}

class PhotoSource {
  const PhotoSource({
    required this.id,
    required this.rawText,
    required this.engine,
  });
  final String id, rawText, engine;
  Map<String, dynamic> toJson() => {
    'id': id,
    'rawText': rawText,
    'engine': engine,
  };
  factory PhotoSource.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final raw = json['rawText'] as String;
    if (!RegExp(r'^[a-zA-Z0-9-]{1,80}$').hasMatch(id) || raw.length > 20000) {
      throw const FormatException('Invalid photo source.');
    }
    return PhotoSource(id: id, rawText: raw, engine: json['engine'] as String);
  }
}
