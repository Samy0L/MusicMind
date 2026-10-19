import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/theory.dart';

MusicalKey key(String tonic, [KeyMode mode = KeyMode.major]) =>
    MusicalKey(SpelledNote.parse(tonic), mode);
void main() {
  test('advanced structures and inversions retain suffixes', () {
    final chord = ChordSymbol.parse('Cmaj13(#11,b9)/E');
    expect(chord.quality, 'maj');
    expect(chord.extensions, [13]);
    expect(chord.alterations, ['#11', 'b9']);
    expect(chord.transpose(key('C'), key('D')).toString(), 'Dmaj13(#11,b9)/F#');
    expect(
      transposeChart('Dm7 G7(b9) C/E N.C.', key('C'), key('Db')),
      'Ebm7 Ab7(b9) Db/F N.C.',
    );
  });
  test('minor and chromatic borrowed chords preserve spelling', () {
    expect(
      transposeChart(
        'Am E7/G# Dm F',
        key('A', KeyMode.minor),
        key('C', KeyMode.minor),
      ),
      'Cm G7/B Fm Ab',
    );
    expect(transposeChart('Fb Cb/Gb', key('Cb'), key('C')), 'F C/G');
  });
  test('bracket anchors preserve lyrics, whitespace, and line endings', () {
    const chart = '[C]A line  [G/B]here\r\n[Am7]Next';
    expect(
      transposeChart(chart, key('C'), key('D')),
      '[D]A line  [A/C#]here\r\n[Bm7]Next',
    );
  });
  test('round trips preserve spelling including double accidentals', () {
    const chart = 'Cmaj7 Dm9 G7(b9) F#dim7/Ab';
    for (final tonic in [
      'C',
      'Db',
      'D',
      'Eb',
      'E',
      'F',
      'G',
      'Ab',
      'A',
      'Bb',
      'B',
    ]) {
      expect(
        transposeChart(
          transposeChart(chart, key('C'), key(tonic)),
          key(tonic),
          key('C'),
        ),
        chart,
      );
    }
  });
  test('invalid and ambiguous input fails without partial output', () {
    expect(transposeChart('Cbb/E##', key('C'), key('C')), 'Cbb/E##');
    expect(
      () => transposeChart('Abb', key('C'), key('Db')),
      throwsFormatException,
    );
    for (final text in [
      'Cwat',
      'C/H',
      '[C',
      '[]',
      '[C[Dm]]',
      'These are lyrics',
      'C7/9',
    ]) {
      expect(
        () => transposeChart(text, key('C'), key('D')),
        throwsFormatException,
      );
    }
    expect(
      () => transposeChart('C', key('C'), key('D', KeyMode.minor)),
      throwsFormatException,
    );
  });
}
