import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/categories.dart';
import '../../models/publication.dart';
import '../../state/publications_controller.dart';
import '../theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/list_controls.dart';
import '../widgets/publication_badge.dart';

enum _Sort {
  custom('Your order'),
  name('Name A–Z');

  const _Sort(this.label);
  final String label;
}

enum _Filter {
  all('All sources'),
  on('Shown'),
  off('Hidden'),
  added('Added by you');

  const _Filter(this.label);
  final String label;
}

enum _Group {
  category('Category'),
  none('No grouping');

  const _Group(this.label);
  final String label;
}

/// Current publications, grouped by category, with editing and reordering.
class SourcesScreen extends StatefulWidget {
  const SourcesScreen({super.key});

  @override
  State<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends State<SourcesScreen> {
  final _link = TextEditingController();
  String _query = '';
  _Sort _sort = _Sort.custom;
  _Filter _filter = _Filter.all;
  _Group _group = _Group.category;
  bool _editing = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _add(PublicationsController controller) {
    final publication = controller.addFromLink(_link.text);
    final messenger = ScaffoldMessenger.of(context);
    if (publication == null) {
      messenger.showSnackBar(const SnackBar(content: Text('That doesn’t look like a website link.')));
      return;
    }
    _link.clear();
    final group = controller.categories.firstWhere(
      (group) => group.publications.any((member) => member.id == publication.id),
      orElse: () => CategoryGroup(publication.category, const []),
    );
    messenger.showSnackBar(
      SnackBar(content: Text('Added ${publication.name} to ${group.name}. Categories rebuilt.')),
    );
  }

  Future<void> _edit(PublicationsController controller, Publication publication) async {
    final name = TextEditingController(text: publication.name);
    var category = publication.category;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit source'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: categoryOrder.contains(category) ? category : null,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final option in categoryOrder.where((option) => option != timeMachine))
                    DropdownMenuItem(value: option, child: Text(option)),
                ],
                onChanged: (value) => setDialogState(() => category = value ?? category),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true && name.text.trim().isNotEmpty) {
      controller.edit(publication.id, name: name.text.trim(), category: category);
    }
    name.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PublicationsController>();
    final scheme = Theme.of(context).colorScheme;
    final query = _query.toLowerCase();

    bool matches(Publication publication) {
      final passesFilter = switch (_filter) {
        _Filter.all => true,
        _Filter.on => controller.isOn(publication.id),
        _Filter.off => !controller.isOn(publication.id),
        _Filter.added => publication.isUserAdded,
      };
      return passesFilter &&
          (query.isEmpty ||
              publication.name.toLowerCase().contains(query) ||
              publication.domain.contains(query));
    }

    List<Publication> ordered(List<Publication> list) {
      final result = list.where(matches).toList();
      if (_sort == _Sort.name) result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return result;
    }

    final current = controller.current;
    final canReorder = _editing && _sort == _Sort.custom && _group == _Group.none && query.isEmpty && _filter == _Filter.all;
    final groups = _group == _Group.category
        ? {
            for (final group in controller.categories)
              if (group.name != timeMachine) group.name: ordered(group.publications),
          }
        : {'': ordered(current)};

    Widget row(Publication publication, int index) => _SourceRow(
          key: ValueKey(publication.id),
          publication: publication,
          on: controller.isOn(publication.id),
          editing: _editing,
          reorderIndex: canReorder ? index : null,
          onToggle: (value) => controller.setOn(publication.id, value),
          onLongPress: () => setState(() => _editing = true),
          onEdit: () => _edit(controller, publication),
          onDelete: () => controller.remove(publication.id),
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sources'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _editing = !_editing),
            child: Text(_editing ? 'Done' : 'Edit'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _link,
                    keyboardType: TextInputType.url,
                    onSubmitted: (_) => _add(controller),
                    decoration: InputDecoration(
                      hintText: 'Paste a website link',
                      prefixIcon: const Icon(Icons.link),
                      filled: true,
                      fillColor: scheme.surfaceContainerLow,
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: () => _add(controller), child: const Text('Add')),
              ],
            ),
          ),
          ListToolbar(
            hint: 'Search sources',
            onQueryChanged: (value) => setState(() => _query = value),
            sort: MenuSpec(_sort.label, [for (final value in _Sort.values) value.label], (index) => setState(() => _sort = _Sort.values[index])),
            filter: MenuSpec(_filter.label, [for (final value in _Filter.values) value.label], (index) => setState(() => _filter = _Filter.values[index])),
            group: MenuSpec(_group.label, [for (final value in _Group.values) value.label], (index) => setState(() => _group = _Group.values[index])),
          ),
          if (_editing)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      canReorder ? 'Drag to reorder.' : 'Choose “Your order” and “No grouping” to drag.',
                      style: AppText.ui(12, color: scheme.onSurfaceVariant),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    onPressed: current.isEmpty
                        ? null
                        : () async {
                            final confirmed = await confirmDelete(
                              context,
                              title: 'Delete all sources?',
                              message: 'This removes ${current.length} sources from your feed. '
                                  'Sources from the collector return if you import them again.',
                            );
                            if (confirmed) controller.removeAll(current.map((publication) => publication.id));
                          },
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text('Delete all'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: canReorder
                ? ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    buildDefaultDragHandles: false,
                    itemCount: current.length,
                    onReorder: (from, to) {
                      final ids = [for (final publication in controller.all) publication.id];
                      final moving = current[from].id;
                      final target = to >= current.length ? null : current[to].id;
                      ids.remove(moving);
                      final insertAt = target == null ? ids.length : ids.indexOf(target);
                      ids.insert(insertAt, moving);
                      controller.reorder(ids);
                    },
                    itemBuilder: (context, index) => row(current[index], index),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      for (final MapEntry(key: heading, value: members) in groups.entries)
                        if (members.isNotEmpty) ...[
                          if (heading.isNotEmpty) GroupHeading(heading, count: members.length),
                          for (final publication in members) row(publication, 0),
                        ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    super.key,
    required this.publication,
    required this.on,
    required this.editing,
    required this.reorderIndex,
    required this.onToggle,
    required this.onLongPress,
    required this.onEdit,
    required this.onDelete,
  });

  final Publication publication;
  final bool on;
  final bool editing;
  final int? reorderIndex;
  final ValueChanged<bool> onToggle;
  final VoidCallback onLongPress;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = [
      publication.domain,
      if (publication.isArchived && publication.note != null) publication.note!,
      if (publication.isUserAdded) 'Added by you · collected once listed in sources.yaml',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              children: [
                PublicationBadge(publication: publication, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(publication.name, style: AppText.ui(15, weight: FontWeight.w500, color: scheme.onSurface)),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.ui(12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (editing) ...[
                  IconButton(tooltip: 'Edit ${publication.name}', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
                  IconButton(
                    tooltip: 'Delete ${publication.name}',
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                  ),
                  if (reorderIndex != null)
                    ReorderableDragStartListener(
                      index: reorderIndex!,
                      child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle)),
                    ),
                ] else
                  Switch(value: on, onChanged: onToggle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
