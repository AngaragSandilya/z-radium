import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/categories.dart';
import '../../models/library_entry.dart';
import '../../state/library_controller.dart';
import '../../state/publications_controller.dart';
import '../reader/reader_screen.dart';
import '../theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/list_controls.dart';
import '../widgets/story_text.dart';

enum _Sort {
  custom('Your order'),
  newest('Newest added'),
  oldest('Oldest added'),
  headline('Headline A–Z'),
  publication('Publication A–Z');

  const _Sort(this.label);
  final String label;
}

enum _Group {
  none('No grouping'),
  publication('Publication'),
  category('Category'),
  month('Month added');

  const _Group(this.label);
  final String label;
}

/// Saved Content or Liked Content: searchable, sortable, groupable, and editable.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.shelf});

  final Shelf shelf;

  static Future<void> open(BuildContext context, Shelf shelf) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LibraryScreen(shelf: shelf)));

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  _Sort _sort = _Sort.custom;
  _Group _group = _Group.none;
  String? _publicationFilter;
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryController>();
    final publications = context.watch<PublicationsController>();
    final scheme = Theme.of(context).colorScheme;
    final all = library.entries(widget.shelf);

    String publicationName(LibraryEntry entry) =>
        publications.byId(entry.story.publicationId)?.name ?? entry.story.domain;
    String categoryName(LibraryEntry entry) {
      final publication = publications.byId(entry.story.publicationId);
      if (publication == null) return miscellany;
      return publication.isArchived ? timeMachine : publication.category;
    }

    final query = _query.toLowerCase();
    var entries = all.where((entry) {
      if (_publicationFilter != null && entry.story.publicationId != _publicationFilter) return false;
      if (query.isEmpty) return true;
      final haystack = [entry.story.headline, entry.story.dek ?? '', ...entry.story.authors, publicationName(entry)]
          .join(' ')
          .toLowerCase();
      return haystack.contains(query);
    }).toList();

    switch (_sort) {
      case _Sort.custom:
        break;
      case _Sort.newest:
        entries.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      case _Sort.oldest:
        entries.sort((a, b) => a.addedAt.compareTo(b.addedAt));
      case _Sort.headline:
        entries.sort((a, b) => a.story.headline.toLowerCase().compareTo(b.story.headline.toLowerCase()));
      case _Sort.publication:
        entries.sort((a, b) => publicationName(a).compareTo(publicationName(b)));
    }

    final canReorder = _editing && _sort == _Sort.custom && _group == _Group.none && query.isEmpty && _publicationFilter == null;
    final groups = switch (_group) {
      _Group.none => {'': entries},
      _Group.publication => groupBy(entries, publicationName),
      _Group.category => groupBy(entries, categoryName),
      _Group.month => groupBy(entries, (entry) => '${monthName(entry.addedAt.month)} ${entry.addedAt.year}'),
    };
    final publicationIds = {for (final entry in all) entry.story.publicationId};

    Widget tile(LibraryEntry entry, int index) => _EntryTile(
          key: ValueKey(entry.story.id),
          entry: entry,
          publicationName: publicationName(entry),
          editing: _editing,
          reorderIndex: canReorder ? index : null,
          onOpen: () => ReaderScreen.open(context, entry.story),
          onLongPress: () => setState(() => _editing = true),
          onDelete: () => library.remove(widget.shelf, entry.story.id),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.shelf.title),
        actions: [
          TextButton(
            onPressed: all.isEmpty ? null : () => setState(() => _editing = !_editing),
            child: Text(_editing ? 'Done' : 'Edit'),
          ),
        ],
      ),
      body: Column(
        children: [
          ListToolbar(
            hint: 'Search ${widget.shelf.title.toLowerCase()}',
            onQueryChanged: (value) => setState(() => _query = value),
            sort: MenuSpec(_sort.label, [for (final value in _Sort.values) value.label], (index) => setState(() => _sort = _Sort.values[index])),
            filter: MenuSpec(
              _publicationFilter == null ? 'All publications' : publications.byId(_publicationFilter!)?.name ?? 'Publication',
              ['All publications', for (final id in publicationIds) publications.byId(id)?.name ?? id],
              (index) => setState(() => _publicationFilter = index == 0 ? null : publicationIds.elementAt(index - 1)),
            ),
            group: MenuSpec(_group.label, [for (final value in _Group.values) value.label], (index) => setState(() => _group = _Group.values[index])),
          ),
          if (_editing && all.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      canReorder ? 'Drag to reorder, or remove pieces.' : 'Choose “Your order” with no grouping to reorder.',
                      style: AppText.ui(12, color: scheme.onSurfaceVariant),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    onPressed: () async {
                      final confirmed = await confirmDelete(
                        context,
                        title: 'Delete all ${widget.shelf.title.toLowerCase()}?',
                        message: 'This removes ${all.length} pieces from ${widget.shelf.title}. It cannot be undone.',
                      );
                      if (confirmed) {
                        library.clear(widget.shelf);
                        setState(() => _editing = false);
                      }
                    },
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text('Delete all'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: entries.isEmpty
                ? Center(
                    child: Text(
                      all.isEmpty
                          ? (widget.shelf == Shelf.saved
                              ? 'Pieces you open or save collect here.'
                              : 'Pieces you like collect here.')
                          : 'Nothing matches.',
                      style: AppText.ui(14, color: scheme.onSurfaceVariant),
                    ),
                  )
                : canReorder
                    ? ReorderableListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        buildDefaultDragHandles: false,
                        itemCount: entries.length,
                        onReorder: (from, to) => library.reorder(widget.shelf, from, to),
                        itemBuilder: (context, index) => tile(entries[index], index),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        children: [
                          for (final MapEntry(key: heading, value: members) in groups.entries) ...[
                            if (heading.isNotEmpty) GroupHeading(heading, count: members.length),
                            for (final entry in members) tile(entry, 0),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    super.key,
    required this.entry,
    required this.publicationName,
    required this.editing,
    required this.reorderIndex,
    required this.onOpen,
    required this.onLongPress,
    required this.onDelete,
  });

  final LibraryEntry entry;
  final String publicationName;
  final bool editing;
  final int? reorderIndex;
  final VoidCallback onOpen;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final story = entry.story;
    final image = story.image;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: editing ? null : onOpen,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 56,
                    height: 76,
                    child: image == null
                        ? const ColoredBox(color: Brand.ink)
                        : CachedNetworkImage(imageUrl: image.url, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        publicationName,
                        style: AppText.ui(12, color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(story.headline, style: AppText.headline(19, color: scheme.onSurface)),
                      const SizedBox(height: 4),
                      Byline(
                        authors: story.authors,
                        style: AppText.ui(12, color: scheme.onSurfaceVariant),
                        nameColor: scheme.onSurface,
                      ),
                    ],
                  ),
                ),
                if (editing) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                  ),
                  if (reorderIndex != null)
                    ReorderableDragStartListener(
                      index: reorderIndex!,
                      child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle)),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
