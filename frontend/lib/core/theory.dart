/// Deterministic, local chord-symbol transformations. No audio inference.
enum KeyMode { major, minor }

enum ChordQuality {
  major,
  minor,
  majorSeventh,
  minorMajor,
  diminished,
  augmented,
  halfDiminished,
}

class ChordAlteration {
  const ChordAlteration(this.degree, this.semitones);
  final int degree, semitones;
}

class SpelledNote {
  const SpelledNote._(this.letter, this.accidental);
  factory SpelledNote(String letter, int accidental) {
    if (!letters.contains(letter) ||
        letter.length != 1 ||
        accidental.abs() > 2) {
      throw const FormatException(
        'Note spelling requires A–G and at most a double accidental.',
      );
    }
    return SpelledNote._(letter, accidental);
  }
  final String letter;
  final int accidental;
  static const letters = 'CDEFGAB';
  static const naturals = [0, 2, 4, 5, 7, 9, 11];
  int get pitchClass => (naturals[letters.indexOf(letter)] + accidental) % 12;
  factory SpelledNote.parse(String text) {
    final match = RegExp(r'^([A-G])([#b]{0,2})$').firstMatch(text);
    if (match == null || (text.contains('#') && text.contains('b'))) {
      throw FormatException('Unsupported note: $text');
    }
    final marks = match[2]!;
    return SpelledNote(
      match[1]!,
      marks.length * (marks.contains('b') ? -1 : 1),
    );
  }
  @override
  String toString() =>
      '$letter${accidental < 0 ? 'b' * -accidental : '#' * accidental}';
}

class MusicalKey {
  const MusicalKey(this.tonic, this.mode);
  final SpelledNote tonic;
  final KeyMode mode;
  List<int> get scale => mode == KeyMode.major
      ? const [0, 2, 4, 5, 7, 9, 11]
      : const [0, 2, 3, 5, 7, 8, 10];
  List<SpelledNote> get notes => List.unmodifiable(
    List.generate(7, (i) {
      final index = (SpelledNote.letters.indexOf(tonic.letter) + i) % 7;
      final accidental = _signed(
        tonic.pitchClass + scale[i] - SpelledNote.naturals[index],
      );
      if (accidental.abs() > 2) {
        throw const FormatException(
          'Scale requires more than double accidentals.',
        );
      }
      return SpelledNote(SpelledNote.letters[index], accidental);
    }),
  );
  List<ChordSymbol> get diatonicTriads {
    final qualities = mode == KeyMode.major
        ? const ['', 'm', 'm', '', '', 'm', 'dim']
        : const ['m', 'dim', '', 'm', 'm', '', ''];
    return List.unmodifiable(
      List.generate(7, (i) => ChordSymbol.parse('${notes[i]}${qualities[i]}')),
    );
  }

  /// Preserve scale degree and chromatic alteration, including borrowed chords.
  SpelledNote transposeNote(SpelledNote note, MusicalKey target) {
    if (mode != target.mode) {
      throw const FormatException(
        'Choose source and target keys in the same mode.',
      );
    }
    final degree =
        (SpelledNote.letters.indexOf(note.letter) -
            SpelledNote.letters.indexOf(tonic.letter)) %
        7;
    final index =
        (SpelledNote.letters.indexOf(target.tonic.letter) + degree) % 7;
    final alteration = _signed(
      note.pitchClass - tonic.pitchClass - scale[degree],
    );
    final accidental = _signed(
      target.tonic.pitchClass +
          target.scale[degree] +
          alteration -
          SpelledNote.naturals[index],
    );
    if (accidental.abs() > 2) {
      throw const FormatException(
        'This spelling requires more than a double accidental. Choose an enharmonic key.',
      );
    }
    return SpelledNote(SpelledNote.letters[index], accidental);
  }
}

int _signed(int value) => (value + 6) % 12 - 6;

class ChordSymbol {
  ChordSymbol._(
    this.root,
    this.quality,
    List<int> extensions,
    List<String> alterations,
    this.bass,
    this.suffix,
  ) : extensions = List.unmodifiable(extensions),
      alterations = List.unmodifiable(alterations);
  final SpelledNote root;
  final String quality;
  final List<int> extensions;
  final List<String> alterations;
  final SpelledNote? bass;
  final String suffix;
  ChordQuality get qualityKind => switch (quality) {
    'm' || 'min' || '-' => ChordQuality.minor,
    'maj' || 'Δ' => ChordQuality.majorSeventh,
    'mMaj' || 'mmaj' => ChordQuality.minorMajor,
    'dim' || 'o' || '°' => ChordQuality.diminished,
    'aug' || '+' => ChordQuality.augmented,
    'ø' => ChordQuality.halfDiminished,
    _ => ChordQuality.major,
  };
  int? get suspension {
    final match = RegExp(r'sus([24])?').firstMatch(suffix);
    return match == null ? null : int.parse(match[1] ?? '4');
  }

  List<int> get additions => List.unmodifiable(
    RegExp(r'add(13|11|9|4|2)').allMatches(suffix).map((m) => int.parse(m[1]!)),
  );
  List<ChordAlteration> get typedAlterations => List.unmodifiable(
    alterations.map(
      (a) => ChordAlteration(
        int.parse(a.substring(1)),
        a.startsWith('b') ? -1 : 1,
      ),
    ),
  );

  factory ChordSymbol.parse(String text) {
    final match = RegExp(
      r'^([A-G](?:#{1,2}|b{1,2})?)(.*?)(?:/([A-G](?:#{1,2}|b{1,2})?))?$',
    ).firstMatch(text);
    if (match == null) throw FormatException('Unsupported chord: $text');
    final suffix = match[2]!;
    final grammar = RegExp(
      r'^(mMaj|mmaj|maj|min|dim|aug|m|-|\+|o|°|ø|Δ)?(6/9|6|7|9|11|13)?(sus2|sus4|sus)?((?:add(?:2|4|9|11|13))?)(\((?:[b#](?:5|9|11|13))(?:,[b#](?:5|9|11|13))*\)|(?:[b#](?:5|9|11|13))*)$',
    );
    final parts = grammar.firstMatch(suffix);
    if (parts == null) {
      throw FormatException('Unsupported chord suffix in $text');
    }
    return ChordSymbol._(
      SpelledNote.parse(match[1]!),
      parts[1] ?? '',
      [if (parts[2] != null) ...parts[2]!.split('/').map(int.parse)],
      RegExp(
        r'[b#](?:13|11|9|5)',
      ).allMatches(suffix).map((m) => m[0]!).toList(),
      match[3] == null ? null : SpelledNote.parse(match[3]!),
      suffix,
    );
  }
  ChordSymbol transpose(MusicalKey source, MusicalKey target) => ChordSymbol._(
    source.transposeNote(root, target),
    quality,
    extensions,
    alterations,
    bass == null ? null : source.transposeNote(bass!, target),
    suffix,
  );
  @override
  String toString() => '$root$suffix${bass == null ? '' : '/$bass'}';
}

/// Bracketed chords are explicit anchors; every other character is untouched.
/// Chord-only input accepts whitespace and bar separators.
String transposeChart(String original, MusicalKey source, MusicalKey target) {
  if (original.length > 20000) {
    throw const FormatException('Chart limit is 20,000 characters.');
  }
  String transform(String token) => token == 'N.C.'
      ? token
      : ChordSymbol.parse(token).transpose(source, target).toString();
  if (original.contains('[') || original.contains(']')) {
    final pattern = RegExp(r'\[([^\[\]\r\n]+)\]');
    final remainder = original.replaceAll(pattern, '');
    if (remainder.contains('[') || remainder.contains(']')) {
      throw const FormatException('Unbalanced or empty chord brackets.');
    }
    return original.replaceAllMapped(pattern, (m) => '[${transform(m[1]!)}]');
  }
  return original.replaceAllMapped(RegExp(r'[^\s|]+'), (m) => transform(m[0]!));
}
