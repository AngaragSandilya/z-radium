import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../domain/categories.dart';
import '../models/publication.dart';

/// The publication list: the collector's registry plus this device's edits.
class PublicationsController extends ChangeNotifier {
  PublicationsController(this._store) {
    final json = _store.readMap(StoreKeys.publications);
    _muted.addAll((json['muted'] as List? ?? const []).cast<String>());
    _removed.addAll((json['removed'] as List? ?? const []).cast<String>());
    _order.addAll((json['order'] as List? ?? const []).cast<String>());
    for (final raw in json['added'] as List? ?? const []) {
      _added.add(Publication.fromJson(raw as Map<String, dynamic>));
    }
    for (final MapEntry(:key, :value) in (json['edits'] as Map? ?? const {}).entries) {
      _edits[key as String] = (value as Map).cast<String, String>();
    }
  }

  final LocalStore _store;
  List<Publication> _registry = const [];
  final Set<String> _muted = {};
  final Set<String> _removed = {};
  final List<String> _order = [];
  final List<Publication> _added = [];
  final Map<String, Map<String, String>> _edits = {};

  List<Publication>? _cache;

  void updateRegistry(List<Publication> registry) {
    if (registry.isEmpty) return;
    _registry = registry;
    _invalidate();
  }

  /// Every publication, in the reader's order.
  List<Publication> get all => _cache ??= _build();

  List<Publication> get current => all.where((publication) => !publication.isArchived).toList();

  List<Publication> get archived => all.where((publication) => publication.isArchived).toList();

  List<CategoryGroup> get categories => buildCategories(all);

  Publication? byId(String id) {
    for (final publication in all) {
      if (publication.id == id) return publication;
    }
    return null;
  }

  bool isOn(String id) => !_muted.contains(id);

  void setOn(String id, bool on) {
    on ? _muted.remove(id) : _muted.add(id);
    _commit();
  }

  void edit(String id, {required String name, required String category}) {
    _edits[id] = {'name': name, 'category': category};
    _commit();
  }

  void remove(String id) {
    _added.removeWhere((publication) => publication.id == id);
    _removed.add(id);
    _order.remove(id);
    _commit();
  }

  void removeAll(Iterable<String> ids) {
    for (final id in ids.toList()) {
      _added.removeWhere((publication) => publication.id == id);
      _removed.add(id);
      _order.remove(id);
    }
    _commit();
  }

  void reorder(List<String> ids) {
    _order
      ..clear()
      ..addAll(ids);
    _commit();
  }

  /// Adds a publication from a pasted website link. Returns null if the link is not usable.
  Publication? addFromLink(String link) {
    var text = link.trim();
    if (text.isEmpty) return null;
    if (!text.startsWith('http')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.host.contains('.')) return null;
    final host = uri.host.replaceFirst(RegExp(r'^www\.'), '');
    final id = host.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final existing = byId(id);
    if (existing != null) return existing;
    final words = host.split('.').first.replaceAll(RegExp(r'[-_]'), ' ');
    final name = words.isEmpty ? host : '${words[0].toUpperCase()}${words.substring(1)}';
    final publication = Publication(
      id: id,
      name: name,
      url: '${uri.scheme}://${uri.host}${uri.path == '/' ? '' : uri.path}',
      category: guessCategory('$host ${uri.path}'),
      isUserAdded: true,
    );
    _removed.remove(id);
    _added.add(publication);
    _commit();
    return publication;
  }

  Map<String, dynamic> export() => {'type': 'sources', 'sources': [for (final publication in all) publication.toJson()]};

  /// Restores muted and added publications from an export.
  int import(Map<String, dynamic> json) {
    var added = 0;
    for (final raw in json['sources'] as List? ?? const []) {
      final publication = Publication.fromJson(raw as Map<String, dynamic>);
      if (byId(publication.id) == null) {
        _added.add(publication.isUserAdded ? publication : _asUserAdded(publication));
        added++;
      }
    }
    _commit();
    return added;
  }

  Publication _asUserAdded(Publication publication) => Publication.fromJson({...publication.toJson(), 'userAdded': true});

  List<Publication> _build() {
    final merged = <Publication>[
      for (final publication in [..._registry, ..._added])
        if (!_removed.contains(publication.id)) _applyEdits(publication),
    ];
    final seen = <String>{};
    final unique = [for (final publication in merged) if (seen.add(publication.id)) publication];
    int position(Publication publication) {
      final index = _order.indexOf(publication.id);
      return index == -1 ? _order.length + unique.indexOf(publication) : index;
    }

    return unique..sort((a, b) => position(a).compareTo(position(b)));
  }

  Publication _applyEdits(Publication publication) {
    final edit = _edits[publication.id];
    return edit == null ? publication : publication.copyWith(name: edit['name'], category: edit['category']);
  }

  void _invalidate() {
    _cache = null;
    notifyListeners();
  }

  void _commit() {
    _store.write(StoreKeys.publications, {
      'muted': _muted.toList(),
      'removed': _removed.toList(),
      'order': _order,
      'added': [for (final publication in _added) publication.toJson()],
      'edits': _edits,
    });
    _invalidate();
  }
}
