import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/design.dart';
import 'package:musicmind/features/tool_surfaces.dart';

void main() {
  for (final width in [360.0, 393.0, 430.0]) {
    testWidgets('tool modules stay readable at ${width.toInt()}dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: Design.theme(Brightness.dark),
          home: const Scaffold(body: SafeArea(child: WorkspaceTools())),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Instrumente inteligente pentru muzicieni'),
        findsOneWidget,
      );
      expect(find.byType(FeaturePanel), findsNWidgets(3));
      for (final title in [
        'Live Chord Detector',
        'Smart Harmonizer',
        'Audio to Sheet Music',
      ]) {
        await tester.ensureVisible(find.text(title));
        expect(find.text(title).hitTestable(), findsOneWidget);
      }
      expect(find.text('Preview · processing unavailable'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sample notation keeps its own width and cannot export', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: Design.theme(Brightness.dark),
        home: const Scaffold(body: TranscriptionPreview()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Key: unknown'), findsOneWidget);
    expect(find.text('BPM: unknown'), findsOneWidget);
    expect(find.text('Meter: unknown'), findsOneWidget);
    expect(
      tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((widget) => widget.painter is SampleStaff),
      isEmpty,
    );
    await tester.ensureVisible(find.text('Show illustrative sample score'));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Exemplu'), findsOneWidget);
    expect(find.textContaining('SAMPLE ONLY'), findsOneWidget);
    final canvas = find.byKey(const ValueKey('sample-score-canvas'));
    expect(tester.getSize(canvas).width, 640);
    final scroll = tester.widget<SingleChildScrollView>(
      find.byKey(const ValueKey('sample-score-scroll')),
    );
    expect(scroll.scrollDirection, Axis.horizontal);
    for (final label in ['Export PDF', 'Export MusicXML']) {
      final button = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(button.onPressed, isNull);
    }
    expect(find.text('Key: unknown'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
