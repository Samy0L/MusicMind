import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/theory.dart';
import 'package:musicmind/core/chart_transform.dart';

void main() {
  test('authored lead-sheet input preserves sections and advanced chords', () {
    const chart =
        'Verse\r\n[Cmaj7]Morning [G/B]light\r\n[Am7]Find a [Fadd9]line\r\n\r\nChorus\r\n[Dm9]Let it [G7(b9)]rise [C6/9/E]again\r\n[N.C.]Breathe';
    const options = ChartOptions(target: 'Eb');
    expect(
      options.transform(chart),
      'Verse\r\n[Ebmaj7]Morning [Bb/D]light\r\n[Cm7]Find a [Abadd9]line\r\n\r\nChorus\r\n[Fm9]Let it [Bb7(b9)]rise [Eb6/9/G]again\r\n[N.C.]Breathe',
    );
    expect(
      const ChartOptions(
        source: 'Eb',
        target: 'C',
      ).transform(options.transform(chart)),
      chart,
    );
  });
  test('typed suspensions, additions, alterations and quality aliases', () {
    final chord = ChordSymbol.parse('Cm7sus4add9(b5,#11)/Eb');
    expect(chord.qualityKind, ChordQuality.minor);
    expect(chord.suspension, 4);
    expect(chord.additions, [9]);
    expect(chord.typedAlterations.map((a) => [a.degree, a.semitones]), [
      [5, -1],
      [11, 1],
    ]);
    expect(ChordSymbol.parse('CmMaj7').qualityKind, ChordQuality.minorMajor);
    expect(ChordSymbol.parse('C6/9/E').extensions, [6, 9]);
    expect(ChordSymbol.parse('Cø7').qualityKind, ChordQuality.halfDiminished);
    expect(ChordSymbol.parse('CΔ7').qualityKind, ChordQuality.majorSeventh);
    expect(ChordSymbol.parse('Csus').suspension, 4);
    expect(ChordSymbol.parse('C#b5').root.toString(), 'C#');
    expect(ChordSymbol.parse('C#b5').alterations, ['b5']);
    expect(() => SpelledNote('H', 0), throwsFormatException);
    expect(() => chord.additions.add(11), throwsUnsupportedError);
  });
  test('scales and diatonic triads use correct letter spellings', () {
    final major = MusicalKey(SpelledNote.parse('F#'), KeyMode.major);
    final minor = MusicalKey(SpelledNote.parse('C'), KeyMode.minor);
    expect(major.notes.map((n) => '$n'), [
      'F#',
      'G#',
      'A#',
      'B',
      'C#',
      'D#',
      'E#',
    ]);
    expect(minor.diatonicTriads.map((c) => '$c'), [
      'Cm',
      'Ddim',
      'Eb',
      'Fm',
      'Gm',
      'Ab',
      'Bb',
    ]);
  });
  test('Roman and Nashville include altered degrees and bass degrees', () {
    const roman = ChartOptions(target: 'C', notation: ChartNotation.roman);
    expect(
      roman.transform('Cmaj7 Dm9 G7/B F#dim7 Ab Bb Cø7 CmMaj7'),
      'Imaj7 ii9 V7/VII #iv°7 bVI bVII iø7 imaj7',
    );
    expect(
      roman
          .copyWith(notation: ChartNotation.nashville)
          .transform('Cmaj7 Dm7 G/B Ab'),
      '1maj7 2m7 5/7 b6',
    );
    expect(
      const ChartOptions(
        source: 'A',
        target: 'A',
        mode: KeyMode.minor,
        notation: ChartNotation.roman,
      ).transform('Am E7/G# F G'),
      'i V7/#VII VI VII',
    );
  });
  test('positive, negative and octave semitone shifts are explicit', () {
    const options = ChartOptions(target: 'C');
    expect(
      options.copyWith(semitones: 1, flats: true).transform('C/E G7'),
      'Db/F Ab7',
    );
    expect(options.copyWith(semitones: -1).transform('C/E'), 'B/D#');
    expect(options.copyWith(semitones: 12).transform('C/E'), 'C/E');
    expect(
      () => options.copyWith(semitones: 25).transform('C'),
      throwsFormatException,
    );
    expect(ChartOptions.fromJson(options.toJson()).toJson(), options.toJson());
  });
  test('concert/written conversion works both directions for Bb, Eb and F', () {
    for (final instrument in [
      TransposingInstrument.bFlat,
      TransposingInstrument.eFlat,
      TransposingInstrument.f,
    ]) {
      final out = ChartOptions(
        target: 'C',
        instrument: instrument,
        output: PitchConvention.written,
      );
      final written = out.transform('Cmaj7/E F G7');
      final back = out.copyWith(
        input: PitchConvention.written,
        output: PitchConvention.concert,
      );
      expect(back.transform(written), 'Cmaj7/E F G7');
    }
    expect(
      const ChartOptions(
        target: 'C',
        instrument: TransposingInstrument.bFlat,
        output: PitchConvention.written,
      ).transform('C/E'),
      'D/F#',
    );
    expect(
      const ChartOptions(
        target: 'C',
        instrument: TransposingInstrument.eFlat,
        output: PitchConvention.written,
      ).transform('C/E'),
      'A/C#',
    );
    expect(
      const ChartOptions(
        target: 'C',
        instrument: TransposingInstrument.f,
        output: PitchConvention.written,
      ).transform('C/E'),
      'G/B',
    );
  });
  test(
    'chord/lyric columns grow together and do not split first lyric word',
    () {
      const options = ChartOptions(
        target: 'Db',
        layout: ChartLayout.chordLines,
      );
      expect(
        options.transform('C     G\r\nHello world'),
        'Db     Ab\r\nHello  world',
      );
      expect(
        options.copyWith(target: 'C').transform('C | G  \nA   B'),
        'C | G  \nA   B',
      );
      expect(options.transform('C|G\nabc'), 'Db|Ab\na bc');
      expect(options.transform('C\nHello'), 'Db\nHello');
      expect(() => options.transform('C\tG\nWords'), throwsFormatException);
      expect(
        () => options.transform('not chords\nWords'),
        throwsFormatException,
      );
    },
  );
  test('inline anchors preserve lyrics verbatim across display changes', () {
    const chart = '[C]A [G/B]word\r\n[N.C.]end';
    expect(
      const ChartOptions(
        target: 'C',
        notation: ChartNotation.roman,
      ).transform(chart),
      '[I]A [V/VII]word\r\n[N.C.]end',
    );
    for (final value in ['[]', '[C', '[C[Dm]]']) {
      expect(
        () => const ChartOptions().transform(value),
        throwsFormatException,
      );
    }
    expect(
      () => const ChartOptions().transform('C' * 20001),
      throwsFormatException,
    );
  });
}
