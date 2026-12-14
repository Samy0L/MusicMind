import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/core/song_search.dart';

void main() {
  bool matches(
    String query,
    String title,
    String text, {
    ChartLayout layout = ChartLayout.inline,
  }) =>
      matchesSongQuery(query: query, title: title, text: text, layout: layout);

  test('search covers title and lyrics with all terms in either field', () {
    const text = '[C]Pașii mei duc [G/B]dorul clar.';
    expect(matches('LUMINA', 'Lumina dimineții', text), isTrue);
    expect(matches('pasii dorul', 'Lumina dimineții', text), isTrue);
    expect(matches('dimineții dorul', 'Lumina dimineții', text), isTrue);
    expect(matches('dimineții absent', 'Lumina dimineții', text), isFalse);
    expect(matches('   \t\n', 'Lumina dimineții', text), isTrue);
    expect(text, '[C]Pașii mei duc [G/B]dorul clar.');
  });

  test(
    'Romanian folding covers uppercase, legacy cedilla and decomposed text',
    () {
      for (final text in [
        'ĂÂÎȘȚ ŞŢ',
        'ăâîșț şţ',
        'a\u0306a\u0302i\u0302s\u0326t\u0326 s\u0327t\u0327',
      ]) {
        expect(matches('AAIST ST', '', text), isTrue, reason: text);
      }
      expect(matches('ȘI ȚARĂ', '', 'si tara'), isTrue);
      expect(matches('s\u0326i t\u0326ara\u0306', '', 'Și țară'), isTrue);
    },
  );

  test(
    'inline chord anchors do not create lyric search hits or split words',
    () {
      const text = '[Cmaj7]Lu[G/B]mina [Am7]strălucește.';
      expect(matches('lumina straluceste', '', text), isTrue);
      expect(matches('maj7', '', text), isFalse);
      expect(matches('g/b', '', text), isFalse);
      expect(matches('strălucește.', '', text), isTrue);
    },
  );

  test('alternating layout searches only actual lyric rows', () {
    const text = 'Cmaj7     G/B\r\nCântă spre zare\r\nAm7   F\r\nA doua zi';
    expect(
      matches('canta zi', '', text, layout: ChartLayout.chordLines),
      isTrue,
    );
    expect(matches('maj7', '', text, layout: ChartLayout.chordLines), isFalse);
    expect(matches('a doua', '', text, layout: ChartLayout.chordLines), isTrue);
  });

  test(
    'chord-only charts are excluded while bracketless lyrics stay searchable',
    () {
      expect(matches('maj7', '', 'Cmaj7 | G/B Am7 F N.C.'), isFalse);
      expect(matches('maj7', 'Maj7 study', 'Cmaj7 | G/B'), isTrue);
      expect(matches('canare', '', 'Un cântec cu o canare.'), isTrue);
      expect(matches('a doua', '', 'A doua zi'), isTrue);
      expect(matches('vorbe.', '', 'Doar vorbe.'), isTrue);
    },
  );
}
