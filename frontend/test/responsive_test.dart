import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/main.dart';
import 'package:musicmind/features/tuner/screen.dart';

void main() {
  testWidgets(
    'headstock labels share string anchors and select the correct string',
    (tester) async {
      int? selected;
      const height = 280.0;
      final area = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                key: area,
                width: 360,
                height: height,
                child: GuitarStrings(
                  notes: const [40, 45, 50, 55, 59, 64],
                  highlighted: null,
                  inTune: false,
                  height: height,
                  onSelected: (index) => selected = index,
                ),
              ),
            ),
          ),
        ),
      );
      final origin = tester.getTopLeft(find.byKey(area));
      for (var index = 0; index < 6; index++) {
        final label = find.byKey(ValueKey('tuner-string-$index'));
        final center = tester.getCenter(label);
        expect(
          center.dy - origin.dy,
          closeTo(height * HeadstockLayout.stringRows[index], .01),
        );
        expect(
          center.dx - origin.dx,
          index < 3 ? lessThan(180) : greaterThan(180),
        );
        await tester.tap(label);
        expect(selected, index);
      }
      expect(
        tester.getCenter(find.byKey(const ValueKey('tuner-string-2'))).dy,
        lessThan(
          tester.getCenter(find.byKey(const ValueKey('tuner-string-1'))).dy,
        ),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('tuner-string-1'))).dy,
        lessThan(
          tester.getCenter(find.byKey(const ValueKey('tuner-string-0'))).dy,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final size in [
    const Size(360, 740),
    const Size(360, 800),
    const Size(393, 852),
    const Size(430, 932),
    const Size(412, 915),
  ]) {
    testWidgets('compact tuner fits $size without scrolling', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      router.go('/tuner');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const MusicMindApp(),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(TunerScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(find.text('Start Tuner').hitTestable(), findsOneWidget);
      expect(find.text('Auto String').hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Auto String')).dy,
        lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
      );
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text('Chromatic'), findsNothing);
      expect(find.textContaining('For best results'), findsNothing);
      for (final removed in [
        'Play one string clearly',
        'Waiting for pitch',
        'No live reading',
      ]) {
        expect(find.text(removed), findsNothing);
      }
      // The controls use the lower viewport instead of leaving a large blank tail.
      expect(
        tester.getTopLeft(find.byType(NavigationBar)).dy -
            tester.getBottomLeft(find.text('Auto String')).dy,
        lessThan(90),
      );
      expect(tester.takeException(), isNull);
    });
  }
  for (final width in [320.0, 600.0, 1440.0]) {
    testWidgets('routes fit ${width.toInt()}px viewport', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      if (width == 320) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const MusicMindApp(),
        ),
      );
      for (final route in [
        '/',
        '/tuner',
        '/transpose',
        '/projects',
        '/settings',
        '/tools',
        '/songs',
        '/chords',
        '/harmonize',
        '/transcribe',
      ]) {
        router.go(route);
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Layout exception at $route, width $width',
        );
      }
    });
  }
}
