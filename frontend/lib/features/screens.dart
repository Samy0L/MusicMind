import 'package:flutter/material.dart';
import '../core/music_visuals.dart';
import '../core/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/storage.dart';
import 'state.dart';

class Tool {
  const Tool(this.path, this.title, this.icon, this.description, this.phase);
  final String path, title, description;
  final IconData icon;
  final int phase;
}

const tools = [
  Tool(
    '/tuner',
    'Guitar Tuner',
    Icons.graphic_eq,
    'Local pitch tracking, alternate tunings and calibration.',
    2,
  ),
  Tool(
    '/chords',
    'Live Chord Detection',
    Icons.mic_none,
    'An editable harmonic timeline with confidence feedback.',
    4,
  ),
  Tool(
    '/transpose',
    'Chord Transposer',
    Icons.swap_vert,
    'Key-aware transposition that preserves chord structure.',
    3,
  ),
  Tool(
    '/harmonize',
    'Smart Harmonizer',
    Icons.auto_awesome,
    'Musical variations with reasons for each change.',
    5,
  ),
  Tool(
    '/transcribe',
    'Audio to Sheet Music',
    Icons.queue_music,
    'Targeted transcription with an editable score.',
    6,
  ),
];

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final routes = ['/', ...tools.map((e) => e.path), '/projects', '/settings'];
    final labels = [
      'Dashboard',
      ...tools.map((e) => e.title),
      'My Projects',
      'Settings',
    ];
    final icons = [
      Icons.dashboard_outlined,
      ...tools.map((e) => e.icon),
      Icons.folder_outlined,
      Icons.settings_outlined,
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      appBar: AppBar(
        title: const Text('MusicMind AI'),
        actions: [
          if (MediaQuery.sizeOf(context).width >= 600)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  'YOUR MUSIC WORKSPACE',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                extended: true,
                selectedIndex: !routes.contains(path)
                    ? 0
                    : routes.indexOf(path),
                onDestinationSelected: (i) => context.go(routes[i]),
                destinations: [
                  for (var i = 0; i < routes.length; i++)
                    NavigationRailDestination(
                      icon: Icon(icons[i]),
                      label: Text(labels[i]),
                    ),
                ],
              ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: path == '/'
                  ? 0
                  : path == '/projects'
                  ? 2
                  : path == '/settings'
                  ? 3
                  : 1,
              onDestinationSelected: (i) =>
                  context.go(['/', '/tools', '/projects', '/settings'][i]),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  label: 'Home',
                ),
                NavigationDestination(icon: Icon(Icons.piano), label: 'Tools'),
                NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  label: 'Projects',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }
}

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title, subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(
      horizontal: MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
      vertical: 16,
    ),
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              fit: StackFit.passthrough,
              children: [
                if (title == 'Cântări')
                  Positioned(
                    right: -16,
                    top: -16,
                    width: 230,
                    height: 110,
                    child: ExcludeSemantics(
                      child: Opacity(
                        opacity: .65,
                        child: CustomPaint(
                          painter: const SongbookGuitarPainter(),
                        ),
                      ),
                    ),
                  ),
                if (title == 'Tools')
                  const Positioned(
                    right: -24,
                    top: -4,
                    width: 240,
                    height: 68,
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        painter: RibbonPainter(Design.accent, opacity: .65),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 4,
                      bottom: title == 'Cântări' ? 16 : 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class ToolGrid extends StatelessWidget {
  const ToolGrid({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth > 950
          ? 3
          : constraints.maxWidth > 550
          ? 2
          : 1;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final tool in tools)
            SizedBox(
              width: (constraints.maxWidth - (columns - 1) * 16) / columns,
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => context.go(tool.path),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          tool.icon,
                          size: 30,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tool.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(tool.description),
                        const SizedBox(height: 16),
                        Text(
                          tool.path == '/tuner'
                              ? 'Available - device validation pending'
                              : tool.path == '/transpose'
                              ? 'Available - local chart transposition'
                              : 'Planned · Phase ${tool.phase}',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    return PageBody(
      title: 'Make room for your next idea.',
      subtitle: 'Your songs, sessions and musical tools in one workspace.',
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Start with a project',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Save a title and notes locally. Audio tools are being built incrementally.',
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.go('/projects'),
                  icon: const Icon(Icons.add),
                  label: const Text('Open my projects'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Explore your tools',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        const ToolGrid(),
        const SizedBox(height: 32),
        Text('Recent projects', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (projects.isEmpty)
          const Text('No projects yet. Create your first project to begin.'),
        for (final project in projects.take(3))
          Card(
            child: ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(project.title),
              subtitle: Text(
                project.description.isEmpty
                    ? 'No notes added'
                    : project.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => context.go('/projects'),
            ),
          ),
      ],
    );
  }
}

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});
  @override
  Widget build(BuildContext context) => const PageBody(
    title: 'Musical tools',
    subtitle:
        'Each module will become available after its processing is validated.',
    children: [ToolGrid()],
  );
}

class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key, required this.tool});
  final Tool tool;
  @override
  Widget build(BuildContext context) => PageBody(
    title: tool.title,
    subtitle: tool.description,
    children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(tool.icon, size: 48),
              const SizedBox(height: 16),
              Text(
                'Scheduled for Phase ${tool.phase}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              const Text(
                'Audio processing is not implemented in this foundation release. No microphone data is being captured and no recognition results are available.',
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.go('/projects'),
                child: const Text('Organize a project'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});
  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  bool busy = false;
  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save. Check storage availability and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([MusicProject? project]) async {
    final title = TextEditingController(text: project?.title ?? '');
    final description = TextEditingController(text: project?.description ?? '');
    final form = GlobalKey<FormState>();
    final route = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(project == null ? 'New project' : 'Edit project'),
        content: SizedBox(
          width: 480,
          child: Form(
            key: form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    autofocus: true,
                    maxLength: 120,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a title'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: description,
                    maxLength: 4000,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final accepted = await Navigator.of(context).push(route);
    await route.completed;
    final newTitle = title.text.trim();
    final newDescription = description.text;
    // Dialog route disposal finishes after its closing animation.

    title.dispose();
    description.dispose();
    if (accepted != true || !mounted) return;
    await perform(() async {
      final value = project == null
          ? ref.read(storeProvider).create(newTitle, newDescription)
          : project.copyWith(title: newTitle, description: newDescription);
      await ref.read(projectsProvider.notifier).save(value);
    });
  }

  Future<void> delete(MusicProject project) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('Delete "${project.title}" from this device?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) {
      await perform(
        () => ref.read(projectsProvider.notifier).remove(project.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    return PageBody(
      title: 'My Projects',
      subtitle:
          'Saved on this device/browser. Server synchronization is not enabled.',
      children: [
        FilledButton.icon(
          onPressed: busy ? null : () => edit(),
          icon: const Icon(Icons.add),
          label: const Text('New project'),
        ),
        const SizedBox(height: 20),
        if (projects.isEmpty)
          const Text(
            'No projects yet. Add a title and notes for your first session.',
          ),
        for (final project in projects)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              title: Text(project.title),
              subtitle: Text(
                '${project.description}\nUpdated ${project.updatedAt.toLocal().toString().split('.').first}',
              ),
              isThreeLine: true,
              onTap: busy ? null : () => edit(project),
              trailing: PopupMenuButton<String>(
                enabled: !busy,
                tooltip: 'Project actions',
                onSelected: (action) {
                  if (action == 'edit') edit(project);
                  if (action == 'delete') delete(project);
                  if (action == 'duplicate') {
                    perform(() {
                      final copy = ref
                          .read(storeProvider)
                          .create(
                            '${project.title.length > 113 ? project.title.substring(0, 113) : project.title} (copy)',
                            project.description,
                            chart: project.chart,
                            photoSource: project.photoSource,
                          );
                      return ref.read(projectsProvider.notifier).save(copy);
                    });
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit / rename')),
                  PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController api, a4;
  late String theme;
  bool saving = false, checking = false;
  String? status;
  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    api = TextEditingController(text: settings.apiUrl);
    a4 = TextEditingController(text: settings.a4.toString());
    theme = settings.theme;
  }

  @override
  void dispose() {
    api.dispose();
    a4.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await ref
          .read(settingsProvider.notifier)
          .save(
            AppSettings(
              theme: theme,
              a4: double.parse(a4.text),
              apiUrl: validateApiUrl(api.text),
            ),
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Settings saved')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings could not be saved. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> check() async {
    String origin;
    try {
      origin = validateApiUrl(api.text);
    } catch (_) {
      setState(() => status = 'Enter a valid HTTP(S) server origin.');
      return;
    }
    setState(() {
      checking = true;
      status = null;
    });
    try {
      final result = await BackendClient(origin).check();
      if (mounted) setState(() => status = result);
    } catch (error) {
      if (mounted) setState(() => status = error.toString());
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(
    title: 'Settings',
    subtitle:
        'Personalize your workspace and connect your development backend.',
    children: [
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: theme,
                decoration: const InputDecoration(labelText: 'Appearance'),
                items: [
                  for (final value in ['dark', 'light', 'system'])
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: saving
                    ? null
                    : (value) => setState(() => theme = value!),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: a4,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'A4 reference (Hz)',
                  helperText: 'Tuner reference pitch. Range 400-480 Hz.',
                ),
                validator: (value) {
                  final hz = double.tryParse(value ?? '');
                  return hz == null || !hz.isFinite || hz < 400 || hz > 480
                      ? 'Enter a frequency from 400 to 480 Hz'
                      : null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: api,
                decoration: const InputDecoration(
                  labelText: 'Backend origin',
                  helperText: 'Android emulator: http://10.0.2.2:8000',
                ),
                validator: (value) {
                  try {
                    validateApiUrl(value ?? '');
                    return null;
                  } catch (_) {
                    return 'Enter an HTTP(S) origin without a path';
                  }
                },
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: saving ? null : save,
                    child: Text(saving ? 'Saving…' : 'Save settings'),
                  ),
                  OutlinedButton(
                    onPressed: checking ? null : check,
                    child: Text(checking ? 'Connecting…' : 'Test connection'),
                  ),
                ],
              ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Semantics(liveRegion: true, child: Text(status!)),
                ),
              const SizedBox(height: 24),
              const Text(
                'Projects are stored locally and may be cleared by browser/device storage cleanup. Tuner microphone input stays on this device. Cloud synchronization is not active.',
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
