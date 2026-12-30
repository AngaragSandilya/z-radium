import 'story.dart';

/// A story kept in Saved Content or Liked Content.
///
/// The story is stored whole so the entry survives after the story
/// drops out of the published feed.
class LibraryEntry {
  const LibraryEntry({required this.story, required this.addedAt});

  final Story story;
  final DateTime addedAt;

  factory LibraryEntry.fromJson(Map<String, dynamic> json) => LibraryEntry(
        story: Story.fromJson(json['story'] as Map<String, dynamic>),
        addedAt: DateTime.parse(json['addedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'story': story.toJson(),
        'addedAt': addedAt.toIso8601String(),
      };
}
