import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/backup.dart';
import '../../models/settings.dart';
import '../../state/library_controller.dart';
import '../../state/publications_controller.dart';
import '../../state/settings_controller.dart';
import '../theme.dart';
import '../widgets/list_controls.dart';
import '../widgets/story_text.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SettingsController>();
    final settings = controller.value;
    final scheme = Theme.of(context).colorScheme;
    void update(Settings Function(Settings current) change) => controller.update(change);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: avatarColors[settings.avatarColor % avatarColors.length],
              child: const Icon(Icons.person, color: Colors.white),
            ),
            title: Text(settings.nickname),
            subtitle: const Text('Profile'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
          ),
          const _Heading('Daily limit'),
          SegmentedButton<DailyLimit>(
            segments: const [
              ButtonSegment(value: DailyLimit.count, label: Text('By count')),
              ButtonSegment(value: DailyLimit.dateRange, label: Text('By date')),
              ButtonSegment(value: DailyLimit.none, label: Text('No limit')),
            ],
            selected: {settings.dailyLimit},
            onSelectionChanged: (selection) => update((current) => current.copyWith(dailyLimit: selection.first)),
          ),
          const SizedBox(height: 10),
          switch (settings.dailyLimit) {
            DailyLimit.count => _CountStepper(
                value: settings.storiesPerDay,
                onChanged: (value) => update((current) => current.copyWith(storiesPerDay: value)),
              ),
            DailyLimit.dateRange => _DateWindowPicker(settings: settings, onChanged: update),
            DailyLimit.none => Text(
                'Every collected piece from your sources shows up.',
                style: AppText.ui(13, color: scheme.onSurfaceVariant),
              ),
          },
          const _Heading('Appearance'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (selection) => update((current) => current.copyWith(themeMode: selection.first)),
          ),
          const _Heading('Feed'),
          _Toggle(
            title: 'Reshuffle when I come back',
            subtitle: settings.reshuffleOnReturn
                ? 'Reopening the app or a network change jumps to different reels, and the one you were on disappears'
                : 'The feed stays where you left it',
            value: settings.reshuffleOnReturn,
            onChanged: (value) => update((current) => current.copyWith(reshuffleOnReturn: value)),
          ),
          const _Heading('Deep watches'),
          _Toggle(
            title: 'Autoplay deep watches',
            subtitle: settings.autoplay ? 'Clips start when their card is on screen' : 'Long-press a clip to play it',
            value: settings.autoplay,
            onChanged: (value) => update((current) => current.copyWith(autoplay: value)),
          ),
          const SizedBox(height: 8),
          _Toggle(
            title: 'Play sound by default',
            subtitle: settings.soundOnByDefault ? 'Clips start with sound' : 'Clips start muted',
            value: settings.soundOnByDefault,
            onChanged: (value) => update((current) => current.copyWith(soundOnByDefault: value)),
          ),
          const _Heading('Your data'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Export'),
            subtitle: const Text('Save Saved Content, Liked Content, Sources, or Settings as files'),
            onTap: () => _export(context),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Import'),
            subtitle: const Text('Bring back a file exported from this app'),
            onTap: () => _import(context),
          ),
        ],
      ),
    );
  }

  Backup _backup(BuildContext context) => Backup(
        library: context.read<LibraryController>(),
        publications: context.read<PublicationsController>(),
        settings: context.read<SettingsController>(),
      );

  Future<void> _export(BuildContext context) async {
    final backup = _backup(context);
    final kinds = await showModalBottomSheet<Set<BackupKind>>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _ExportPicker(),
    );
    if (kinds != null && kinds.isNotEmpty) await backup.export(kinds);
  }

  Future<void> _import(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final summary = await _backup(context).import();
    if (summary != null) messenger.showSnackBar(SnackBar(content: Text(summary)));
  }
}

class _ExportPicker extends StatefulWidget {
  const _ExportPicker();

  @override
  State<_ExportPicker> createState() => _ExportPickerState();
}

class _ExportPickerState extends State<_ExportPicker> {
  final Set<BackupKind> _kinds = BackupKind.values.toSet();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final kind in BackupKind.values)
                CheckboxListTile(
                  value: _kinds.contains(kind),
                  title: Text(kind.label),
                  tileColor: Colors.transparent,
                  onChanged: (checked) => setState(() => checked == true ? _kinds.add(kind) : _kinds.remove(kind)),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _kinds.isEmpty ? null : () => Navigator.of(context).pop(_kinds),
                  child: const Text('Export'),
                ),
              ),
            ],
          ),
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(
          text.toUpperCase(),
          style: AppText.ui(12, weight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurfaceVariant)
              .copyWith(letterSpacing: 1.2),
        ),
      );
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.title, required this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
        tileColor: Theme.of(context).colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );
}

class _CountStepper extends StatelessWidget {
  const _CountStepper({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: const Text('Reels per day'),
        subtitle: const Text('Newest first'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              tooltip: 'Fewer',
              onPressed: value > 1 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 40,
              child: Text('$value', textAlign: TextAlign.center, style: AppText.headline(26)),
            ),
            IconButton.filledTonal(
              tooltip: 'More',
              onPressed: value < 50 ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      );
}

class _DateWindowPicker extends StatelessWidget {
  const _DateWindowPicker({required this.settings, required this.onChanged});

  final Settings settings;
  final void Function(Settings Function(Settings current) change) onChanged;

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) => showDatePicker(
        context: context,
        initialDate: initial ?? DateTime.now(),
        firstDate: DateTime(1990),
        lastDate: DateTime.now(),
      );

  @override
  Widget build(BuildContext context) {
    final window = settings.dateWindow;
    final anchor = settings.anchorDate ?? DateTime.now();
    final detail = switch (window) {
      DateWindow.customRange =>
        '${settings.rangeStart == null ? 'Start' : formatDate(settings.rangeStart!)} – '
            '${settings.rangeEnd == null ? 'Today' : formatDate(settings.rangeEnd!)}',
      DateWindow.specificDate => formatDate(anchor),
      DateWindow.specificMonth => '${monthName(anchor.month)} ${anchor.year}',
      DateWindow.specificYear => '${anchor.year}',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownMenu<DateWindow>(
          initialSelection: window,
          expandedInsets: EdgeInsets.zero,
          label: const Text('Published'),
          dropdownMenuEntries: [
            for (final option in DateWindow.values) DropdownMenuEntry(value: option, label: option.label),
          ],
          onSelected: (value) {
            if (value != null) onChanged((current) => current.copyWith(dateWindow: value));
          },
        ),
        if (detail != null) ...[
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.event),
            title: Text(detail),
            trailing: const Text('Change'),
            onTap: () async {
              if (window == DateWindow.customRange) {
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(1990),
                  lastDate: DateTime.now(),
                );
                if (range != null) {
                  onChanged((current) => current.copyWith(rangeStart: range.start, rangeEnd: range.end));
                }
              } else {
                final picked = await _pickDate(context, settings.anchorDate);
                if (picked != null) onChanged((current) => current.copyWith(anchorDate: picked));
              }
            },
          ),
        ],
      ],
    );
  }
}
