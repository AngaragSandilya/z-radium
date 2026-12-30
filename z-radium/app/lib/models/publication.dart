import 'package:flutter/painting.dart';

/// A publication the collector visits: a magazine, a journal, a channel of deep watches.
class Publication {
  const Publication({
    required this.id,
    required this.name,
    required this.url,
    required this.category,
    this.subcategory,
    this.note,
    this.logo,
    this.isArchived = false,
    this.isUserAdded = false,
  });

  final String id;
  final String name;
  final String url;
  final String category;
  final String? subcategory;

  /// Status note for a closed publication, such as "Closed Dec 2024".
  final String? note;
  final String? logo;
  final bool isArchived;

  /// Added on this device; the collector picks it up once it is in sources.yaml.
  final bool isUserAdded;

  String get domain {
    final uri = Uri.tryParse(url);
    final host = uri?.host ?? url;
    final path = uri?.path ?? '';
    final trimmed = host.startsWith('www.') ? host.substring(4) : host;
    return path.length > 1 ? '$trimmed$path' : trimmed;
  }

  /// The single letter shown when no logo is available.
  String get monogram {
    final letters = name.replaceAll(RegExp(r'^(The|A)\s+', caseSensitive: false), '');
    return letters.isEmpty ? '?' : String.fromCharCode(letters.runes.first).toUpperCase();
  }

  /// A stable colour per publication for its monogram badge.
  Color get badgeColor {
    const palette = [
      Color(0xFFA8532C), Color(0xFF3F6E5A), Color(0xFF2F4B7C), Color(0xFF4A4D72),
      Color(0xFF7A3A3A), Color(0xFF2E5A6E), Color(0xFF4A5A2A), Color(0xFF6B5B2E),
      Color(0xFF5B3F6E), Color(0xFF2F5D50), Color(0xFF6E4A3F), Color(0xFF3F4F6E),
    ];
    final hash = id.codeUnits.fold<int>(0, (sum, unit) => (sum * 31 + unit) & 0x7fffffff);
    return palette[hash % palette.length];
  }

  Publication copyWith({String? name, String? category}) => Publication(
        id: id,
        name: name ?? this.name,
        url: url,
        category: category ?? this.category,
        subcategory: subcategory,
        note: note,
        logo: logo,
        isArchived: isArchived,
        isUserAdded: isUserAdded,
      );

  factory Publication.fromJson(Map<String, dynamic> json) => Publication(
        id: json['id'] as String,
        name: json['name'] as String,
        url: json['url'] as String,
        category: json['category'] as String? ?? 'Miscellany',
        subcategory: json['subcategory'] as String?,
        note: json['note'] as String?,
        logo: json['logo'] as String?,
        isArchived: json['status'] == 'archived',
        isUserAdded: json['userAdded'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'url': url,
        'category': category,
        if (subcategory != null) 'subcategory': subcategory,
        if (note != null) 'note': note,
        if (logo != null) 'logo': logo,
        'status': isArchived ? 'archived' : 'active',
        if (isUserAdded) 'userAdded': true,
      };
}
