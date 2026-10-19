import 'theory.dart';

enum ChartNotation { symbols, roman, nashville }

enum ChartLayout { inline, chordLines }

enum PitchConvention { concert, written }

enum TransposingInstrument {
  concert('Concert / guitar / piano', 0, 0),
  bFlat('B-flat instrument', -2, -1),
  eFlat('E-flat instrument', -9, -5),
  f('F instrument', -7, -4);

  const TransposingInstrument(
    this.label,
    this.soundingSemitones,
    this.letterSteps,
  );
  final String label;
  final int soundingSemitones, letterSteps;
}

int signedInterval(int value) => (value + 6) % 12 - 6;

SpelledNote shiftSpelling(SpelledNote note, int semitones, int letters) {
  final index = (SpelledNote.letters.indexOf(note.letter) + letters) % 7;
  final accidental = signedInterval(
    note.pitchClass + semitones - SpelledNote.naturals[index],
  );
  if (accidental.abs() > 2) {
    throw const FormatException(
      'Instrument conversion requires more than a double accidental.',
    );
  }
  return SpelledNote(SpelledNote.letters[index], accidental);
}

MusicalKey offsetKey(MusicalKey key, int semitones, {bool flats = false}) {
  if (semitones % 12 == 0) return key;
  final names = flats
      ? const ['C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B']
      : const ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
  return MusicalKey(
    SpelledNote.parse(names[(key.tonic.pitchClass + semitones) % 12]),
    key.mode,
  );
}

MusicalKey writtenKey(MusicalKey concert, TransposingInstrument instrument) =>
    MusicalKey(
      shiftSpelling(
        concert.tonic,
        -instrument.soundingSemitones,
        -instrument.letterSteps,
      ),
      concert.mode,
    );

String degreeName(
  SpelledNote note,
  MusicalKey key, {
  bool roman = false,
  bool lower = false,
}) {
  final degree =
      (SpelledNote.letters.indexOf(note.letter) -
          SpelledNote.letters.indexOf(key.tonic.letter)) %
      7;
  final alteration = signedInterval(
    note.pitchClass - key.tonic.pitchClass - key.scale[degree],
  );
  final prefix = alteration < 0 ? 'b' * -alteration : '#' * alteration;
  final number = roman
      ? const ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'][degree]
      : '${degree + 1}';
  return '$prefix${lower ? number.toLowerCase() : number}';
}

String chordNotation(
  ChordSymbol chord,
  MusicalKey key,
  ChartNotation notation,
) {
  if (notation == ChartNotation.symbols) return chord.toString();
  final roman = notation == ChartNotation.roman;
  final minor = [
    ChordQuality.minor,
    ChordQuality.minorMajor,
    ChordQuality.diminished,
    ChordQuality.halfDiminished,
  ].contains(chord.qualityKind);
  var suffix = chord.suffix;
  if (roman) {
    suffix = suffix.substring(chord.quality.length);
    suffix =
        '${switch (chord.qualityKind) {
          ChordQuality.diminished => '°',
          ChordQuality.halfDiminished => 'ø',
          ChordQuality.augmented => '+',
          ChordQuality.majorSeventh || ChordQuality.minorMajor => 'maj',
          _ => '',
        }}$suffix';
  }
  final root = degreeName(chord.root, key, roman: roman, lower: roman && minor);
  final bass = chord.bass == null
      ? ''
      : '/${degreeName(chord.bass!, key, roman: roman)}';
  return '$root$suffix$bass';
}

/// Chord-line conversion is explicit, so lyric words are never auto-detected.
/// Unicode text uses Dart character positions (UTF-16); use monospaced text.
String mapChart(
  String text,
  String Function(String) transform,
  ChartLayout layout,
) {
  if (text.length > 20000) {
    throw const FormatException('Chart limit is 20,000 characters.');
  }
  String token(String value) => value == 'N.C.' ? value : transform(value);
  if (layout == ChartLayout.chordLines) {
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i += 2) {
      final chordLine = lines[i].replaceAll('\r', '');
      if (chordLine.contains('\t')) {
        throw const FormatException(
          'Replace tabs with spaces for chord/lyric column alignment.',
        );
      }
      final matches = RegExp(r'[^\s|]+|\|').allMatches(chordLine).toList();
      final lyricLine = i + 1 < lines.length
          ? lines[i + 1].replaceAll('\r', '')
          : '';
      final ending = lines[i].endsWith('\r') ? '\r' : '';
      var rendered = '';
      var lyrics = lyricLine;
      var displacement = 0;
      var previousEnd = 0;
      var pendingGrowth = 0;
      for (final match in matches) {
        final replacement = match[0] == '|' ? '|' : token(match[0]!);
        if (pendingGrowth > 0) {
          final insertion = match.start + displacement;
          if (insertion < lyrics.length) {
            lyrics =
                '${lyrics.substring(0, insertion)}${' ' * pendingGrowth}${lyrics.substring(insertion)}';
          }
          displacement += pendingGrowth;
        }
        final start = match.start + displacement;
        final gap = start - rendered.length;
        if (gap > 0) rendered += ' ' * gap;
        rendered += replacement;
        final delta = replacement.length - match[0]!.length;
        // Never consume a following lyric anchor when a symbol grows.
        pendingGrowth = delta > 0 ? delta : 0;
        previousEnd = match.end;
      }
      if (matches.isEmpty) {
        rendered = chordLine;
      } else {
        rendered += chordLine.substring(previousEnd);
      }
      lines[i] = '$rendered$ending';
      if (i + 1 < lines.length) {
        lines[i + 1] = '$lyrics${lines[i + 1].endsWith('\r') ? '\r' : ''}';
      }
    }
    return lines.join('\n');
  }
  if (text.contains('[') || text.contains(']')) {
    final pattern = RegExp(r'\[([^\[\]\r\n]+)\]');
    final remainder = text.replaceAll(pattern, '');
    if (remainder.contains('[') || remainder.contains(']')) {
      throw const FormatException('Unbalanced or empty chord brackets.');
    }
    return text.replaceAllMapped(pattern, (m) => '[${token(m[1]!)}]');
  }
  return text.replaceAllMapped(RegExp(r'[^\s|]+'), (m) => token(m[0]!));
}

class ChartOptions {
  const ChartOptions({
    this.source = 'C',
    this.target = 'D',
    this.mode = KeyMode.major,
    this.semitones = 0,
    this.flats = false,
    this.notation = ChartNotation.symbols,
    this.layout = ChartLayout.inline,
    this.input = PitchConvention.concert,
    this.output = PitchConvention.concert,
    this.instrument = TransposingInstrument.concert,
  });
  final String source, target;
  final KeyMode mode;
  final int semitones;
  final bool flats;
  final ChartNotation notation;
  final ChartLayout layout;
  final PitchConvention input, output;
  final TransposingInstrument instrument;
  MusicalKey get sourceConcert => MusicalKey(SpelledNote.parse(source), mode);
  MusicalKey get targetConcert => offsetKey(
    MusicalKey(SpelledNote.parse(target), mode),
    semitones,
    flats: flats,
  );
  MusicalKey get inputKey => input == PitchConvention.written
      ? writtenKey(sourceConcert, instrument)
      : sourceConcert;
  MusicalKey get outputKey => output == PitchConvention.written
      ? writtenKey(targetConcert, instrument)
      : targetConcert;
  String transform(String text, {ChartNotation? display}) {
    if (semitones < -24 || semitones > 24) {
      throw const FormatException('Semitone offset must be -24 through 24.');
    }
    return mapChart(
      text,
      (token) => chordNotation(
        ChordSymbol.parse(token).transpose(inputKey, outputKey),
        outputKey,
        display ?? notation,
      ),
      layout,
    );
  }

  Map<String, dynamic> toJson() => {
    'source': source,
    'target': target,
    'mode': mode.name,
    'semitones': semitones,
    'flats': flats,
    'notation': notation.name,
    'layout': layout.name,
    'input': input.name,
    'output': output.name,
    'instrument': instrument.name,
  };
  factory ChartOptions.fromJson(Map<String, dynamic> json) {
    final options = ChartOptions(
      source: json['source'] as String,
      target: json['target'] as String,
      mode: KeyMode.values.byName(json['mode'] as String),
      semitones: json['semitones'] as int,
      flats: json['flats'] as bool,
      notation: ChartNotation.values.byName(json['notation'] as String),
      layout: ChartLayout.values.byName(json['layout'] as String),
      input: PitchConvention.values.byName(json['input'] as String),
      output: PitchConvention.values.byName(json['output'] as String),
      instrument: TransposingInstrument.values.byName(
        json['instrument'] as String,
      ),
    );
    SpelledNote.parse(options.source);
    SpelledNote.parse(options.target);
    if (options.semitones < -24 || options.semitones > 24) {
      throw const FormatException('Invalid semitone offset.');
    }
    options.inputKey;
    options.outputKey;
    return options;
  }
  ChartOptions copyWith({
    String? source,
    String? target,
    KeyMode? mode,
    int? semitones,
    bool? flats,
    ChartNotation? notation,
    ChartLayout? layout,
    PitchConvention? input,
    PitchConvention? output,
    TransposingInstrument? instrument,
  }) => ChartOptions(
    source: source ?? this.source,
    target: target ?? this.target,
    mode: mode ?? this.mode,
    semitones: semitones ?? this.semitones,
    flats: flats ?? this.flats,
    notation: notation ?? this.notation,
    layout: layout ?? this.layout,
    input: input ?? this.input,
    output: output ?? this.output,
    instrument: instrument ?? this.instrument,
  );
}
