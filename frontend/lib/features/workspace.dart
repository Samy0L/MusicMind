import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/design.dart';
import '../core/music_visuals.dart';
import 'songs.dart';
import 'tuner/screen.dart';
import 'tool_surfaces.dart';

export 'tool_surfaces.dart';

/// Owns the main pages for the lifetime of the route shell. Kept pages retain
/// their widget state and the tuner's auto-dispose provider subscription.
class MusicWorkspace extends StatefulWidget {
  const MusicWorkspace({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  State<MusicWorkspace> createState() => _MusicWorkspaceState();
}

class _MusicWorkspaceState extends State<MusicWorkspace> {
  static const paths = ['/songs', '/tuner', '/tools'];
  late final PageController pages;
  late int selected;
  bool get mainPage => paths.contains(widget.path);
  @override
  void initState() {
    super.initState();
    selected = paths.contains(widget.path) ? paths.indexOf(widget.path) : 1;
    pages = PageController(initialPage: selected);
  }

  @override
  void didUpdateWidget(MusicWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (mainPage && paths.indexOf(widget.path) != selected) {
      selected = paths.indexOf(widget.path);
      if (pages.hasClients) pages.jumpToPage(selected);
    }
  }

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void backToPrevious() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(paths[selected]);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: mainPage ? widget.path == '/tuner' : context.canPop(),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(mainPage ? '/tuner' : paths[selected]);
    },
    child: Scaffold(
      appBar: AppBar(
        key: ValueKey('workspace-header-${widget.path}'),
        leading: mainPage ? null : BackButton(onPressed: backToPrevious),
        title: const _Brand(),
        actions: [
          IconButton(
            tooltip: 'My Projects',
            onPressed: () => context.push('/projects'),
            icon: const Icon(Icons.folder_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: MusicAtmosphere(
        child: SafeArea(
          child: IndexedStack(
            index: mainPage ? 0 : 1,
            children: [
              PageView(
                controller: pages,
                onPageChanged: (index) {
                  if (index == selected) return;
                  setState(() => selected = index);
                  context.go(paths[index]);
                },
                children: const [
                  _RetainedPage(child: SongsScreen()),
                  _RetainedPage(child: TunerScreen()),
                  _RetainedPage(child: WorkspaceTools()),
                ],
              ),
              widget.child,
            ],
          ),
        ),
      ),
      bottomNavigationBar: !mainPage
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(44),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Theme.of(context).colorScheme.surfaceContainerHigh
                              .withValues(alpha: .95),
                          Theme.of(
                            context,
                          ).colorScheme.surface.withValues(alpha: .92),
                        ],
                      ),
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withValues(alpha: .8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Design.accent.withValues(alpha: .06),
                          blurRadius: 24,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: AnimatedAlign(
                                alignment: Alignment(selected - 1.0, 0),
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                child: FractionallySizedBox(
                                  widthFactor: .3,
                                  heightFactor: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(36),
                                      border: Border.all(
                                        color: Design.accent.withValues(
                                          alpha: .5,
                                        ),
                                      ),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Design.accent.withValues(alpha: .35),
                                          Design.accent.withValues(alpha: .08),
                                          Design.accent.withValues(alpha: .22),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Design.accent.withValues(
                                            alpha: .09,
                                          ),
                                          blurRadius: 16,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        NavigationBar(
                          selectedIndex: selected,
                          indicatorColor: Colors.transparent,
                          indicatorShape: const StadiumBorder(),
                          onDestinationSelected: (index) =>
                              context.go(paths[index]),
                          destinations: const [
                            NavigationDestination(
                              icon: Icon(Icons.menu_book_outlined, size: 27),
                              label: 'Cântări',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.graphic_eq_rounded),
                              label: 'Tuner',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.grid_view_rounded),
                              label: 'Tools',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AudioMark(size: 30, color: scheme.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: 'MusicMind ',
              children: [
                TextSpan(
                  text: 'AI',
                  style: TextStyle(color: scheme.primary),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _RetainedPage extends StatefulWidget {
  const _RetainedPage({required this.child});
  final Widget child;
  @override
  State<_RetainedPage> createState() => _RetainedPageState();
}

class _RetainedPageState extends State<_RetainedPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
