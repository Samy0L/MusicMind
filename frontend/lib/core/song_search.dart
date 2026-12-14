import 'chart_transform.dart';
import 'theory.dart';

/// Folds Romanian spelling variants for lookup without changing song content.
String _foldSearchText(String value) => value
    .toLowerCase()
    .replaceAll(RegExp('[ăâ]'), 'a')
    .replaceAll('î', 'i')
    .replaceAll(RegExp('[șş]'), 's')
    .replaceAll(RegExp('[țţ]'), 't')
    // Romanian decomposed breve, circumflex, comma-below and cedilla.
    .replaceAll(RegExp('[\u0306\u0302\u0326\u0327]'), '');

String _searchableLyrics(String text, ChartLayout layout) {
  if (layout == ChartLayout.chordLines) {
    return text
        .split('\n')
        .indexed
        .where((line) => line.$1.isOdd)
        .map((line) => line.$2)
        .join('\n');
  }
  if (text.contains('[')) {
    // No space is inserted: a chord may be anchored inside a lyric syllable.
    return text.replaceAll(RegExp(r'\[[^\[\]\r\n]+\]'), '');
  }
  final tokens = text.split(RegExp(r'[\s|]+')).where((s) => s.isNotEmpty);
  final onlyChords = tokens.every((token) {
    if (token == 'N.C.') return true;
    try {
      ChordSymbol.parse(token);
      return true;
    } on FormatException {
      return false;
    }
  });
  return onlyChords ? '' : text;
}

/// Every whitespace-separated query term must occur in the title or lyrics.
/// Explicit chord symbols and alternating chord rows are excluded from lookup.
bool matchesSongQuery({
  required String query,
  required String title,
  required String text,
  required ChartLayout layout,
}) {
  final terms = _foldSearchText(
    query,
  ).split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
  if (terms.isEmpty) return true;
  final searchable = _foldSearchText(
    '$title\n${_searchableLyrics(text, layout)}',
  );
  return terms.every(searchable.contains);
}
