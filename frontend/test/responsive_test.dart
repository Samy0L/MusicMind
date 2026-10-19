import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/main.dart';

void main() {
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
