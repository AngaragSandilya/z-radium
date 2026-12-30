import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../models/library_entry.dart';
import '../models/story.dart';

enum Shelf {
  saved('Saved Content'),
  liked('Liked Content');

  const Shelf(this.title);
  final String title;
}

/// Saved and liked stories, plus where the reader left off in each.
class LibraryController extends ChangeNotifier {
  LibraryController(this._store) {
    final json = _store.readMap(StoreKeys.library);
    for (final shelf in Shelf.values) {
      _shelves[shelf] = [
        for (final entry in json[shelf.name] as List? ?? const [])
          LibraryEntry.fromJson(entry as Map<String, dynamic>),
      ];
    }
    _positions.addAll((json['positions'] as Map? ?? const {}).cast<String, num>());
  }

  final LocalStore _store;
  final Map<Shelf, List<LibraryEntry>> _shelves = {};

  /// Scroll offset in pixels per story URL.
  final Map<String, num> _positions = {};

  List<LibraryEntry> entries(Shelf shelf) => List.unmodifiable(_shelves[shelf]!);

  bool contains(Shelf shelf, String storyId) => _shelves[shelf]!.any((entry) => entry.story.id == storyId);

  void toggle(Shelf shelf, Story story) =>
      contains(shelf, story.id) ? remove(shelf, story.id) : add(shelf, story);

  void add(Shelf shelf, Story story) {
    if (contains(shelf, story.id)) return;
    _shelves[shelf]!.insert(0, LibraryEntry(story: story, addedAt: DateTime.now()));
    _commit();
  }

  void remove(Shelf shelf, String storyId) {
    _shelves[shelf]!.removeWhere((entry) => entry.story.id == storyId);
    _commit();
  }

  void clear(Shelf shelf) {
    _shelves[shelf]!.clear();
    _commit();
  }

  void reorder(Shelf shelf, int oldIndex, int newIndex) {
    final list = _shelves[shelf]!;
    final entry = list.removeAt(oldIndex);
    list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, entry);
    _commit();
  }

  double? positionFor(String url) => _positions[url]?.toDouble();

  void rememberPosition(String url, double offset) {
    _positions[url] = offset.round();
    _commit(notify: false);
  }

  Map<String, dynamic> exportShelf(Shelf shelf) => {
        'type': shelf.name,
        'entries': [for (final entry in _shelves[shelf]!) entry.toJson()],
      };

  /// Merges entries from an export, skipping stories already on the shelf.
  int importShelf(Shelf shelf, Map<String, dynamic> json) {
    var added = 0;
    for (final raw in json['entries'] as List? ?? const []) {
      final entry = LibraryEntry.fromJson(raw as Map<String, dynamic>);
      if (!contains(shelf, entry.story.id)) {
        _shelves[shelf]!.add(entry);
        added++;
      }
    }
    _commit();
    return added;
  }

  void _commit({bool notify = true}) {
    _store.write(StoreKeys.library, {
      for (final shelf in Shelf.values) shelf.name: [for (final entry in _shelves[shelf]!) entry.toJson()],
      'positions': _positions,
    });
    if (notify) notifyListeners();
  }
}
