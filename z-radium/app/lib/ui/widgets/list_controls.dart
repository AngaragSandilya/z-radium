import 'package:flutter/material.dart';

import '../theme.dart';

/// One dropdown in a list toolbar: its current label, choices, and handler.
class MenuSpec {
  const MenuSpec(this.label, this.options, this.onSelected);

  final String label;
  final List<String> options;
  final ValueChanged<int> onSelected;
}

/// Search field plus Sort, Filter, and Group menus.
class ListToolbar extends StatelessWidget {
  const ListToolbar({
    super.key,
    required this.hint,
    required this.onQueryChanged,
    required this.sort,
    required this.filter,
    required this.group,
  });

  final String hint;
  final ValueChanged<String> onQueryChanged;
  final MenuSpec sort;
  final MenuSpec filter;
  final MenuSpec group;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(
        children: [
          TextField(
            onChanged: onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: scheme.surfaceContainerLow,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _MenuChip(icon: Icons.swap_vert, spec: sort),
                const SizedBox(width: 8),
                _MenuChip(icon: Icons.filter_list, spec: filter),
                const SizedBox(width: 8),
                _MenuChip(icon: Icons.view_agenda_outlined, spec: group),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuChip extends StatelessWidget {
  const _MenuChip({required this.icon, required this.spec});

  final IconData icon;
  final MenuSpec spec;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [
          for (var i = 0; i < spec.options.length; i++)
            MenuItemButton(onPressed: () => spec.onSelected(i), child: Text(spec.options[i])),
        ],
        builder: (context, controller, _) => ActionChip(
          avatar: Icon(icon, size: 18),
          label: Text(spec.label),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}

class GroupHeading extends StatelessWidget {
  const GroupHeading(this.title, {super.key, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Text(
        '${title.toUpperCase()} · $count',
        style: AppText.ui(12, weight: FontWeight.w600, color: scheme.onSurfaceVariant).copyWith(letterSpacing: 1),
      ),
    );
  }
}

/// Groups items by key, keeping first-seen key order.
Map<String, List<T>> groupBy<T>(Iterable<T> items, String Function(T item) keyOf) {
  final groups = <String, List<T>>{};
  for (final item in items) {
    (groups[keyOf(item)] ??= []).add(item);
  }
  return groups;
}

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String monthName(int month) => _monthNames[month - 1];
