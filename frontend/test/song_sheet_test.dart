import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/chart_transform.dart';
import 'package:musicmind/features/transpose/song_sheet.dart';

void main() {
  test('bracket anchors align and adjacent long chords do not overlap', () {
    final rows = songRows(
      '[Cmaj7]Hi[G/B]there\nPlain lyrics\n',
      ChartLayout.inline,
    );
    expect(rows[0].chords, 'Cmaj7 G/B');
    expect(rows[0].lyrics, 'Hi    there');
    expect(rows[1].lyrics, 'Plain lyrics');
    expect(rows[2].lyrics, '');
    expect(songRows('C   G\nSing along', ChartLayout.chordLines).single, (
      chords: 'C   G',
      lyrics: 'Sing along',
    ));
  });

  testWidgets('song sheet supports narrow screens and lyrics only', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SongSheet(
            title: 'My song',
            text: '[C]Sing [G]along',
            layout: ChartLayout.inline,
            showChords: false,
          ),
        ),
      ),
    );
    expect(find.text('Sing along', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
