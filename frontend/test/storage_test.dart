import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicmind/core/storage.dart';

void main() {
  late LocalStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = LocalStore(await SharedPreferences.getInstance());
  });
  test('projects survive reload; identifiers and timestamps persist', () async {
    final first = store.create('Session', 'Verse idea');
    final second = store.create('Session copy', first.description);
    expect(first.id, isNot(second.id));
    await store.writeProjects([first, second]);
    final reloaded = LocalStore(
      await SharedPreferences.getInstance(),
    ).readProjects();
    expect(reloaded.first.toJson(), first.toJson());
    await store.writeProjects([second]);
    expect(store.readProjects().single.id, second.id);
  });
  test('settings persist; origins and calibration are validated', () async {
    await store.writeSettings(
      const AppSettings(
        theme: 'light',
        a4: 442,
        apiUrl: 'http://10.0.2.2:8000',
      ),
    );
    expect(store.readSettings().a4, 442);
    expect(store.readSettings().theme, 'light');
    expect(() => validateApiUrl('ftp://localhost'), throwsFormatException);
    expect(
      () => validateApiUrl('https://user:password@localhost'),
      throwsFormatException,
    );
    expect(
      () => validateApiUrl('https://localhost/path'),
      throwsFormatException,
    );
    expect(
      () => AppSettings.fromJson({
        'theme': 'dark',
        'a4': 0,
        'apiUrl': 'http://localhost',
      }),
      throwsFormatException,
    );
  });
  test('corrupt storage raises without overwriting evidence', () async {
    await store.preferences.setString(LocalStore.projectsKey, '{broken');
    expect(store.readProjects, throwsFormatException);
    expect(store.preferences.getString(LocalStore.projectsKey), '{broken');
  });
  test('title validation and empty state', () {
    expect(store.readProjects(), isEmpty);
    expect(() => store.create('  ', ''), throwsFormatException);
    expect(
      () => store.create(List.filled(121, 'x').join(), ''),
      throwsFormatException,
    );
    expect(
      jsonDecode(jsonEncode(store.create(' Tune ', '').toJson()))['title'],
      'Tune',
    );
  });
}
