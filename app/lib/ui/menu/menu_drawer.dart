import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../models/settings.dart';
import '../../state/library_controller.dart';
import '../../state/publications_controller.dart';
import '../../state/settings_controller.dart';
import '../info/info_page.dart';
import '../library/library_screen.dart';
import '../settings/profile_screen.dart';
import '../settings/settings_screen.dart';
import '../sources/sources_screen.dart';
import '../sources/time_machine_screen.dart';
import '../theme.dart';
import '../widgets/logo_mark.dart';

class MenuDrawer extends StatelessWidget {
  const MenuDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final library = context.watch<LibraryController>();
    final publications = context.watch<PublicationsController>();
    final settings = context.watch<SettingsController>().value;

    void go(Widget screen) {
      Navigator.of(context)
        ..pop()
        ..push(MaterialPageRoute<void>(builder: (_) => screen));
    }

    return Drawer(
      width: 322,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 34),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const LogoTile(),
                        const SizedBox(width: 10),
                        Text(AppConfig.appName, style: AppText.wordmark(24, color: scheme.onSurface)),
                        const Spacer(),
                        IconButton.filledTonal(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _ShelfTile(
                      icon: const Icon(Icons.bookmark_border, color: Brand.save),
                      title: Shelf.saved.title,
                      count: library.entries(Shelf.saved).length,
                      onTap: () => go(const LibraryScreen(shelf: Shelf.saved)),
                    ),
                    const SizedBox(height: 8),
                    _ShelfTile(
                      icon: const Icon(Icons.favorite_border, color: Brand.like),
                      title: Shelf.liked.title,
                      count: library.entries(Shelf.liked).length,
                      onTap: () => go(const LibraryScreen(shelf: Shelf.liked)),
                    ),
                    const SizedBox(height: 14),
                    for (final page in InfoPage.all)
                      _TextLink(label: page.title, onTap: () => go(InfoScreen(page: page))),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: _SectionTile(
                            icon: const Icon(Icons.layers_outlined, color: Color(0xFF8FB8FF)),
                            title: 'Sources',
                            count: publications.current.length,
                            onTap: () => go(const SourcesScreen()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SectionTile(
                            icon: const Icon(Icons.history, color: Brand.archive),
                            title: 'Time Machine Feed',
                            count: publications.archived.length,
                            onTap: () => go(const TimeMachineScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Divider(color: scheme.outlineVariant),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => go(const ProfileScreen()),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: avatarColors[settings.avatarColor % avatarColors.length],
                                    child: const Icon(Icons.person, color: Colors.white, size: 20),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      settings.nickname,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.ui(15, weight: FontWeight.w500, color: scheme.onSurface),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Settings',
                          onPressed: () => go(const SettingsScreen()),
                          icon: const Icon(Icons.settings_outlined),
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
}

class _ShelfTile extends StatelessWidget {
  const _ShelfTile({required this.icon, required this.title, required this.count, required this.onTap});

  final Widget icon;
  final String title;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      minTileHeight: 60,
      leading: icon,
      title: Text(title, style: AppText.ui(16, weight: FontWeight.w500, color: scheme.onSurface)),
      trailing: Text('$count', style: AppText.ui(14, color: scheme.onSurfaceVariant)),
      onTap: onTap,
    );
  }
}

class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            const SizedBox(width: 6),
            Expanded(child: Text(label, style: AppText.ui(14, color: scheme.onSurfaceVariant))),
            Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.icon, required this.title, required this.count, required this.onTap});

  final Widget icon;
  final String title;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              icon,
              const SizedBox(height: 8),
              Text(title, style: AppText.ui(15, weight: FontWeight.w500, color: scheme.onSurface, height: 1.2)),
              const SizedBox(height: 4),
              Text('$count', style: AppText.ui(13, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
