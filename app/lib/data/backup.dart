import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../models/settings.dart';
import '../state/library_controller.dart';
import '../state/publications_controller.dart';
import '../state/settings_controller.dart';

enum BackupKind {
  saved('Saved Content'),
  liked('Liked Content'),
  sources('Sources'),
  settings('Settings');

  const BackupKind(this.label);
  final String label;
}

/// Exports and imports the reader's data as JSON files.
class Backup {
  const Backup({required this.library, required this.publications, required this.settings});

  final LibraryController library;
  final PublicationsController publications;
  final SettingsController settings;

  /// Writes one file per kind and opens the share sheet so the reader can keep them.
  Future<void> export(Set<BackupKind> kinds) async {
    final directory = await getTemporaryDirectory();
    final stamp = fileTimestamp(DateTime.now());
    final files = <XFile>[];
    for (final kind in kinds) {
      final path = '${directory.path}/${AppConfig.fileSlug}_${kind.name}_$stamp.json';
      await File(path).writeAsString(const JsonEncoder.withIndent('  ').convert(_document(kind)));
      files.add(XFile(path, mimeType: 'application/json'));
    }
    await SharePlus.instance.share(ShareParams(files: files, subject: '${AppConfig.appName} export'));
  }

  /// Reads an exported file and merges it in. Returns a summary for the reader.
  Future<String?> import() async {
    final file = await openFile(
      acceptedTypeGroups: const [XTypeGroup(label: 'JSON', extensions: ['json'], mimeTypes: ['application/json'])],
    );
    if (file == null) return null;
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } on FormatException {
      return 'That file isn’t a ${AppConfig.appName} export.';
    }
    switch (json['type']) {
      case 'saved':
        return 'Added ${library.importShelf(Shelf.saved, json)} pieces to Saved Content.';
      case 'liked':
        return 'Added ${library.importShelf(Shelf.liked, json)} pieces to Liked Content.';
      case 'sources':
        return 'Added ${publications.import(json)} sources.';
      case 'settings':
        settings.replace(Settings.fromJson(json['settings'] as Map<String, dynamic>));
        return 'Settings restored.';
      default:
        return 'That file isn’t a ${AppConfig.appName} export.';
    }
  }

  Map<String, dynamic> _document(BackupKind kind) => switch (kind) {
        BackupKind.saved => library.exportShelf(Shelf.saved),
        BackupKind.liked => library.exportShelf(Shelf.liked),
        BackupKind.sources => publications.export(),
        BackupKind.settings => {'type': 'settings', 'settings': settings.value.toJson()},
      };
}

/// "2026-11-28_0945-IST": local date and time with the time zone abbreviation.
String fileTimestamp(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  final zone = now.timeZoneName.replaceAll(RegExp(r'[^A-Za-z0-9+\-]'), '');
  return '${now.year}-${two(now.month)}-${two(now.day)}_${two(now.hour)}${two(now.minute)}-$zone';
}
