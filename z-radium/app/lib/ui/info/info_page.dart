import 'package:flutter/material.dart';

import '../theme.dart';

/// A block of an information page: a heading or a paragraph.
sealed class InfoBlock {
  const InfoBlock(this.text);
  final String text;
}

class InfoHeading extends InfoBlock {
  const InfoHeading(super.text);
}

class InfoParagraph extends InfoBlock {
  const InfoParagraph(super.text);
}

class InfoPage {
  const InfoPage(this.title, this.blocks);

  final String title;
  final List<InfoBlock> blocks;

  static const all = [about, forPublishers, privacy, terms, acknowledgements];

  static const about = InfoPage('About', [
    InfoParagraph('Z-Radium (say ‘zed radium’): long reads, reel-style. The feed works like the apps that are hard '
        'to put down, but every card is a long read or a deep watch (its film counterpart) from a publication you chose.'),
    InfoParagraph('A small batch arrives each morning. When it runs out, the feed ends, by design.'),
    InfoHeading('Version'),
    InfoParagraph('1.0'),
  ]);

  static const forPublishers = InfoPage('For publishers', [
    InfoParagraph('Z-Radium sends readers to your website. It never hosts your articles.'),
    InfoHeading('What we show'),
    InfoParagraph('Your publication’s name, a piece’s headline, dek, and byline, the date, the lead image with its '
        'credit, and a link that opens the piece on your own site.'),
    InfoHeading('What we never do'),
    InfoParagraph('Copy or cache full text, strip ads or paywalls, hide your web address, or place our ads next to '
        'your content.'),
    InfoHeading('How we collect'),
    InfoParagraph('Once a day, our collector reads your public pages. It follows robots.txt and waits between '
        'requests.'),
    InfoHeading('Removal or changes'),
    InfoParagraph('To remove your publication or a single piece, or to change how it appears, contact us. We '
        'acknowledge within 24 hours and act within 72 hours.'),
  ]);

  static const privacy = InfoPage('Privacy Policy', [
    InfoHeading('What stays on your phone'),
    InfoParagraph('Your likes, saves, reading positions, sources, nickname, and settings are stored only on this '
        'device. There is no account, and none of it is sent to us.'),
    InfoHeading('What we don’t collect'),
    InfoParagraph('No analytics, no advertising identifiers, no tracking, and no location.'),
    InfoHeading('Publisher websites'),
    InfoParagraph('A full piece loads from the publisher’s own website, and that site’s privacy policy applies '
        'there.'),
    InfoHeading('Sharing'),
    InfoParagraph('Sharing creates an image and a link on your phone and hands them to the app you pick.'),
    InfoHeading('Deleting your data'),
    InfoParagraph('Delete items from Saved Content or Liked Content, or clear the app’s storage, to remove '
        'everything.'),
  ]);

  static const terms = InfoPage('Terms of Use', [
    InfoHeading('Publisher content'),
    InfoParagraph('Every long read, deep watch, and image belongs to its publisher and author. The app shows a headline, '
        'a dek, a byline, and a link, and sends you to the publisher to read the piece.'),
    InfoHeading('Paywalls'),
    InfoParagraph('Some publishers charge for access or limit free articles. Those limits are theirs, and the app '
        'respects them.'),
    InfoHeading('Removal'),
    InfoParagraph('Publishers and authors can ask for a source or a piece to be removed. See For publishers.'),
  ]);

  static const acknowledgements = InfoPage('Acknowledgements', [
    InfoParagraph('Thanks to the editors and writers of every publication in Sources, and to those in the Time '
        'Machine Feed whose archives are still online after they closed.'),
    InfoHeading('Fonts'),
    InfoParagraph('Instrument Serif, Inter, and Space Grotesk, under the SIL Open Font License 1.1.'),
  ]);
}

class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key, required this.page});

  final InfoPage page;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(page.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
        children: [
          for (final block in page.blocks)
            switch (block) {
              InfoHeading(:final text) => Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 6),
                  child: Text(
                    text.toUpperCase(),
                    style: AppText.ui(12, weight: FontWeight.w600, color: scheme.onSurfaceVariant)
                        .copyWith(letterSpacing: 1),
                  ),
                ),
              InfoParagraph(:final text) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(text, style: AppText.ui(15, color: scheme.onSurface, height: 1.6)),
                ),
            },
        ],
      ),
    );
  }
}
