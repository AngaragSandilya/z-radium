/// One piece in the feed: a long read (essay, feature, guide) or a deep watch (a film).
class Story {
  const Story({
    required this.id,
    required this.publicationId,
    required this.url,
    required this.headline,
    this.dek,
    this.authors = const [],
    this.published,
    this.section,
    this.readingMinutes,
    this.image,
    this.clip,
    this.isArchive = false,
  });

  final String id;
  final String publicationId;
  final String url;
  final String headline;

  /// The standfirst under the headline, as the publisher wrote it.
  final String? dek;
  final List<String> authors;
  final DateTime? published;
  final String? section;
  final int? readingMinutes;
  final StoryImage? image;
  final StoryClip? clip;

  /// From a closed publication, shown in the Time Machine feed.
  final bool isArchive;

  /// The film counterpart of a long read.
  bool get isDeepWatch => clip != null;

  /// A playable media file (as opposed to a hosted player page).
  bool get hasPlayableClip => clip?.format == ClipFormat.file;

  String get domain {
    final host = Uri.tryParse(url)?.host ?? '';
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  factory Story.fromJson(Map<String, dynamic> json) => Story(
        id: json['id'] as String,
        publicationId: json['sourceId'] as String,
        url: json['url'] as String,
        headline: json['headline'] as String,
        dek: json['dek'] as String?,
        authors: (json['authors'] as List?)?.cast<String>() ?? const [],
        published: DateTime.tryParse(json['published'] as String? ?? ''),
        section: json['section'] as String?,
        readingMinutes: json['readingMinutes'] as int?,
        image: json['image'] == null ? null : StoryImage.fromJson(json['image'] as Map<String, dynamic>),
        clip: json['clip'] == null ? null : StoryClip.fromJson(json['clip'] as Map<String, dynamic>),
        isArchive: json['archive'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': publicationId,
        'url': url,
        'headline': headline,
        if (dek != null) 'dek': dek,
        if (authors.isNotEmpty) 'authors': authors,
        if (published != null) 'published': published!.toIso8601String(),
        if (section != null) 'section': section,
        if (readingMinutes != null) 'readingMinutes': readingMinutes,
        if (image != null) 'image': image!.toJson(),
        if (clip != null) 'clip': clip!.toJson(),
        'archive': isArchive,
      };
}

class StoryImage {
  const StoryImage({required this.url, this.credit, this.caption});

  final String url;

  /// The credit line exactly as the publisher printed it.
  final String? credit;
  final String? caption;

  factory StoryImage.fromJson(Map<String, dynamic> json) => StoryImage(
        url: json['url'] as String,
        credit: json['credit'] as String?,
        caption: json['caption'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'url': url,
        if (credit != null) 'credit': credit,
        if (caption != null) 'caption': caption,
      };
}

enum ClipFormat { file, embed }

class StoryClip {
  const StoryClip({required this.url, required this.format, this.credit});

  final String url;
  final ClipFormat format;

  /// The credit line exactly as the publisher printed it.
  final String? credit;

  factory StoryClip.fromJson(Map<String, dynamic> json) => StoryClip(
        url: json['url'] as String,
        format: json['format'] == 'file' ? ClipFormat.file : ClipFormat.embed,
        credit: json['credit'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'url': url,
        'format': format.name,
        if (credit != null) 'credit': credit,
      };
}
