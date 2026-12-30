import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/feed_client.dart';
import '../data/local_store.dart';
import '../models/settings.dart';
import '../models/story.dart';
import 'publications_controller.dart';
import 'settings_controller.dart';

enum FeedMode { current, timeMachine }

/// The reels feed: which stories show, in what order, and where the reader is.
class FeedController extends ChangeNotifier {
  FeedController({
    required LocalStore store,
    required FeedClient client,
    required this.settings,
    required this.publications,
  })  : _store = store,
        _client = client {
    final state = _store.readMap(StoreKeys.feedState);
    _hidden.addAll((state['hidden'] as List? ?? const []).cast<String>());
    _seed = state['seed'] as int? ?? 0;
    _mode = state['mode'] == FeedMode.timeMachine.name ? FeedMode.timeMachine : FeedMode.current;
    _deepWatchesOnly = state['deepWatchesOnly'] as bool? ?? false;
    _currentId = state['currentId'] as String?;

    _snapshot = _client.cached();
    publications.updateRegistry(_snapshot.publications);
    settings.addListener(_invalidate);
    publications.addListener(_invalidate);

    // Reopening the app counts as coming back: the last story slips away.
    if (_currentId != null) reshuffle();
  }

  final LocalStore _store;
  final FeedClient _client;
  final SettingsController settings;
  final PublicationsController publications;

  static const _maxHidden = 300;

  FeedSnapshot _snapshot = FeedSnapshot.empty;
  final List<String> _hidden = [];
  int _seed = 0;
  FeedMode _mode = FeedMode.current;
  bool _deepWatchesOnly = false;
  String? _currentId;
  bool _loading = false;
  List<Story>? _cache;

  /// Increments whenever the feed jumps, so the view can return to the top.
  int reshuffleCount = 0;

  FeedMode get mode => _mode;
  bool get deepWatchesOnly => _deepWatchesOnly;
  bool get isLoading => _loading;
  bool get hasContent => _snapshot.stories.isNotEmpty;

  List<Story> get stories => _cache ??= _build();

  Future<void> refresh() async {
    _loading = true;
    notifyListeners();
    final snapshot = await _client.fetch();
    _loading = false;
    if (snapshot != null) {
      _snapshot = snapshot;
      publications.updateRegistry(snapshot.publications);
    }
    _invalidate();
  }

  void setCurrent(Story? story) {
    if (story?.id == _currentId) return;
    _currentId = story?.id;
    _persist();
  }

  void setMode(FeedMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    _jumpToTop();
  }

  void setDeepWatchesOnly(bool value) {
    _deepWatchesOnly = value;
    _jumpToTop();
  }

  /// Hides the story on screen and deals the rest in a new order.
  ///
  /// Mirrors how reel apps behave after a reopen or a network change:
  /// the reel you were on is gone, even if you scroll back.
  void reshuffle() {
    if (!settings.value.reshuffleOnReturn) return;
    final current = _currentId;
    if (current != null && !_hidden.contains(current)) {
      _hidden.add(current);
      if (_hidden.length > _maxHidden) _hidden.removeRange(0, _hidden.length - _maxHidden);
    }
    _seed = Random().nextInt(1 << 31) + 1;
    _currentId = null;
    _jumpToTop();
  }

  List<Story> _build() {
    final now = DateTime.now();
    final config = settings.value;
    final wantArchive = _mode == FeedMode.timeMachine;
    var list = _snapshot.stories.where((story) {
      final publication = publications.byId(story.publicationId);
      return publication != null &&
          publications.isOn(publication.id) &&
          story.isArchive == wantArchive &&
          (!_deepWatchesOnly || story.isDeepWatch) &&
          !_hidden.contains(story.id) &&
          (wantArchive || config.admits(story.published, now));
    }).toList();

    if (_seed != 0) {
      list.sort((a, b) => _rank(a).compareTo(_rank(b)));
    } else {
      list.sort((a, b) => (b.published ?? DateTime(0)).compareTo(a.published ?? DateTime(0)));
    }
    if (config.dailyLimit == DailyLimit.count && !wantArchive) {
      list = list.take(config.storiesPerDay).toList();
    }
    return list;
  }

  /// A stable pseudo-random rank for a story under the current seed.
  int _rank(Story story) {
    var hash = 0x811c9dc5 ^ _seed;
    for (final unit in story.id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  void _jumpToTop() {
    reshuffleCount++;
    _persist();
    _invalidate();
  }

  void _invalidate() {
    _cache = null;
    notifyListeners();
  }

  void _persist() {
    _store.write(StoreKeys.feedState, {
      'hidden': _hidden,
      'seed': _seed,
      'mode': _mode.name,
      'deepWatchesOnly': _deepWatchesOnly,
      if (_currentId != null) 'currentId': _currentId!,
    });
  }

  @override
  void dispose() {
    settings.removeListener(_invalidate);
    publications.removeListener(_invalidate);
    super.dispose();
  }
}
