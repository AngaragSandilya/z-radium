import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:z_radium/models/publication.dart';
import 'package:z_radium/models/story.dart';
import 'package:z_radium/ui/widgets/story_text.dart';

void main() {
  testWidgets('byline joins two names with an ampersand', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Byline(authors: ['Jane Doe', 'Ravi Kumar'], style: TextStyle(fontSize: 13))),
    );
    expect(find.text('by Jane Doe & Ravi Kumar', findRichText: true), findsOneWidget);
  });

  testWidgets('byline uses the serial comma for three or more names', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Byline(authors: ['Jane Doe', 'Ravi Kumar', 'Sam Lee'], style: TextStyle(fontSize: 13)),
      ),
    );
    expect(find.text('by Jane Doe, Ravi Kumar, & Sam Lee', findRichText: true), findsOneWidget);
  });

  group('credits', () {
    const publication = Publication(id: 'aeon', name: 'Aeon', url: 'https://aeon.co', category: 'Ideas & philosophy');

    Story story(String? credit) => Story(
          id: 'a',
          publicationId: 'aeon',
          url: 'https://aeon.co/essays/a',
          headline: 'A',
          published: DateTime.utc(2026, 11, 16),
          image: StoryImage(url: 'https://aeon.co/a.jpg', credit: credit),
        );

    test('labels a picture credit as Image', () {
      expect(mediaCredit(story('Jane Doe/Agency'), showingClip: false), 'Image: Jane Doe/Agency');
    });

    test('replaces the publisher\'s own label', () {
      expect(mediaCredit(story('Photo: Jane Doe'), showingClip: false), 'Image: Jane Doe');
      expect(mediaCredit(story('Photograph by Jane Doe'), showingClip: false), 'Image: Jane Doe');
    });

    test('labels a playing clip as Clip', () {
      final film = Story(
        id: 'b',
        publicationId: 'aeon',
        url: 'https://aeon.co/videos/b',
        headline: 'B',
        clip: const StoryClip(url: 'https://media.example.org/b.mp4', format: ClipFormat.file, credit: 'Video: Lena Dahl'),
      );
      expect(mediaCredit(film, showingClip: true), 'Clip: Lena Dahl');
    });

    test('gives no media credit when the publisher gives none', () {
      expect(mediaCredit(story(null), showingClip: false), isNull);
    });

    test('copyright names the publication and year', () {
      expect(copyrightLine(story(null), publication), '© Aeon, 2026');
    });
  });
}
