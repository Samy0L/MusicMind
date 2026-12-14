import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';
import 'package:musicmind/features/state.dart';
import 'package:musicmind/features/screens.dart';
import 'package:musicmind/features/tuner/screen.dart';
import 'package:musicmind/main.dart';

void main() {
  testWidgets('pushed details preserve root state and pop in route order', (
    tester,
  ) async {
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
    final tunerState = tester.state(find.byType(TunerScreen));
    await tester.tap(find.byTooltip('My Projects'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(PageView).hitTestable(), findsNothing);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectsScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/tuner');
    expect(tester.state(find.byType(TunerScreen)), same(tunerState));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('floating navigation clears Android gesture area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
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
    final navigation = tester.getRect(find.byType(NavigationBar));
    expect(navigation.bottom, lessThanOrEqualTo(852 - 34));
    expect(navigation.center.dx, 393 / 2);
    for (final label in ['Cântări', 'Tuner', 'Tools']) {
      expect(find.text(label).last.hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
