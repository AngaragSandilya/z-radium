import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../state/feed_controller.dart';
import '../../state/library_controller.dart';
import '../../state/publications_controller.dart';
import '../../state/settings_controller.dart';
import '../library/library_screen.dart';
import '../menu/menu_drawer.dart';
import '../reader/reader_preloader.dart';
import '../theme.dart';
import 'story_card.dart';

/// The home screen: a vertical feed of full-screen story cards.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _pageController = PageController();
  int _page = 0;
  int _seenReshuffle = 0;
  bool? _muted;

  @override
  void initState() {
    super.initState();
    final feed = context.read<FeedController>();
    _seenReshuffle = feed.reshuffleCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      feed.refresh();
      _onPageShown(0);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageShown(int index) {
    setState(() => _page = index);
    final stories = context.read<FeedController>().stories;
    final story = index < stories.length ? stories[index] : null;
    context.read<FeedController>().setCurrent(story);
    if (story != null) ReaderPreloader.instance.prepare(story);
  }

  void _returnToTop(FeedController feed) {
    _seenReshuffle = feed.reshuffleCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      _onPageShown(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<FeedController>();
    final publications = context.watch<PublicationsController>();
    final settings = context.watch<SettingsController>().value;
    final muted = _muted ?? !settings.soundOnByDefault;
    if (feed.reshuffleCount != _seenReshuffle) _returnToTop(feed);
    final stories = feed.stories;
    final insets = MediaQuery.paddingOf(context);
    final inTimeMachine = feed.mode == FeedMode.timeMachine;

    return Scaffold(
      backgroundColor: Colors.black,
      drawer: const MenuDrawer(),
      body: Builder(
        builder: (context) => Stack(
          children: [
            if (stories.isEmpty)
              _EmptyFeed(loading: feed.isLoading, configured: AppConfig.hasFeed, hasContent: feed.hasContent)
            else
              RefreshIndicator(
                onRefresh: feed.refresh,
                child: PageView.builder(
                  controller: _pageController,
                  scrollDirection: Axis.vertical,
                  itemCount: stories.length + 1,
                  onPageChanged: _onPageShown,
                  itemBuilder: (context, index) {
                    if (index == stories.length) return _EndCard(count: stories.length, timeMachine: inTimeMachine);
                    final story = stories[index];
                    final publication = publications.byId(story.publicationId);
                    if (publication == null) return const SizedBox.shrink();
                    return StoryCard(
                      key: ValueKey(story.id),
                      story: story,
                      publication: publication,
                      active: index == _page,
                      muted: muted,
                      onToggleSound: () => setState(() => _muted = !muted),
                    );
                  },
                ),
              ),
            Positioned(
              top: insets.top + 12,
              left: 8,
              child: IconButton(
                tooltip: 'Menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu, color: Colors.white, size: 28, shadows: [Shadow(blurRadius: 6)]),
              ),
            ),
            Positioned(
              top: insets.top + 80,
              right: 20,
              child: _DeepWatchesOnlyToggle(
                on: feed.deepWatchesOnly,
                onChanged: (value) => context.read<FeedController>().setDeepWatchesOnly(value),
              ),
            ),
            if (inTimeMachine)
              Positioned(
                top: insets.top + 20,
                left: 0,
                right: 0,
                child: Center(
                  child: ActionChip(
                    avatar: const Icon(Icons.history, size: 16, color: Brand.archive),
                    label: const Text('Time Machine Feed'),
                    labelStyle: AppText.ui(13, weight: FontWeight.w600, color: Colors.white),
                    backgroundColor: const Color(0xBF28183C),
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onPressed: () => context.read<FeedController>().setMode(FeedMode.current),
                    tooltip: 'Back to today’s feed',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DeepWatchesOnlyToggle extends StatelessWidget {
  const _DeepWatchesOnlyToggle({required this.on, required this.onChanged});

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: on,
        label: 'Deep watches only',
        child: Material(
          color: on ? Colors.white : const Color(0x52000000),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onChanged(!on),
            child: SizedBox.square(
              dimension: 44,
              child: Icon(Icons.videocam_outlined, size: 22, color: on ? const Color(0xFF121315) : Colors.white),
            ),
          ),
        ),
      );
}

class _EndCard extends StatelessWidget {
  const _EndCard({required this.count, required this.timeMachine});

  final int count;
  final bool timeMachine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final saved = context.watch<LibraryController>().entries(Shelf.saved).length;
    return ColoredBox(
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (timeMachine ? 'End of the archive batch' : 'End of today’s batch').toUpperCase(),
              style: AppText.ui(11, color: scheme.onSurfaceVariant).copyWith(letterSpacing: 1.6),
            ),
            const SizedBox(height: 16),
            Text(
              timeMachine ? 'Back to the present?' : 'That’s all for today.',
              style: AppText.headline(44, color: scheme.onSurface),
            ),
            const SizedBox(height: 16),
            Text(
              timeMachine
                  ? '$count pieces from publications that have closed. Their archives are still online.'
                  : '$count pieces from your sources. A new batch arrives tomorrow morning.',
              style: AppText.ui(15, color: scheme.onSurfaceVariant, height: 1.55),
            ),
            const SizedBox(height: 22),
            OutlinedButton(
              onPressed: () => LibraryScreen.open(context, Shelf.saved),
              child: Text('Open Saved Content ($saved)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({required this.loading, required this.configured, required this.hasContent});

  final bool loading;
  final bool configured;
  final bool hasContent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final String message;
    if (loading) {
      message = 'Fetching this morning’s batch…';
    } else if (!configured) {
      message = 'No feed address is set. Build the app with --dart-define=FEED_URL=<your feed.json address>.';
    } else if (hasContent) {
      message = 'Nothing matches your sources and daily limit. Change them in Settings or Sources.';
    } else {
      message = 'The feed could not be reached. Pull down to try again.';
    }
    return ColoredBox(
      color: scheme.surface,
      child: RefreshIndicator(
        onRefresh: context.read<FeedController>().refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(32, 220, 32, 32),
          children: [
            if (loading) const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 20),
            Text(message, style: AppText.ui(15, color: scheme.onSurfaceVariant, height: 1.55)),
          ],
        ),
      ),
    );
  }
}
