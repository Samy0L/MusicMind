import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/storage.dart';
import 'core/design.dart';
import 'features/screens.dart';
import 'features/state.dart';
import 'features/workspace.dart';
import 'features/transpose/screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = LocalStore(await SharedPreferences.getInstance());
    store.readProjects();
    store.readSettings();
    runApp(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const MusicMindApp(),
      ),
    );
  } catch (_) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Local storage could not be opened. Existing data has not been overwritten. Check browser storage permissions or device storage, then retry.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: main, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final router = GoRouter(
  initialLocation: '/tuner',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          MusicWorkspace(path: state.uri.path, child: child),
      routes: [
        GoRoute(path: '/', redirect: (_, _) => '/tuner'),
        GoRoute(path: '/songs', builder: (_, _) => const SizedBox.shrink()),
        GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen()),
        GoRoute(path: '/projects', builder: (_, _) => const ProjectsScreen()),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        GoRoute(path: '/tools', builder: (_, _) => const SizedBox.shrink()),
        for (final tool in tools)
          GoRoute(
            path: tool.path,
            builder: (_, _) => tool.path == '/tuner'
                ? const SizedBox.shrink()
                : tool.path == '/transpose'
                ? const TransposeScreen()
                : tool.path == '/transcribe'
                ? const TranscriptionPreview()
                : AnalysisModulePreview(tool: tool),
          ),
      ],
    ),
  ],
);

class MusicMindApp extends ConsumerWidget {
  const MusicMindApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'MusicMind AI',
      debugShowCheckedModeBanner: false,
      theme: Design.theme(Brightness.light),
      darkTheme: Design.theme(Brightness.dark),
      themeMode: switch (settings.theme) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      },
      routerConfig: router,
    );
  }
}
