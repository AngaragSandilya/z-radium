import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/publication.dart';
import '../../models/story.dart';
import '../../state/library_controller.dart';
import '../../state/settings_controller.dart';
import '../reader/reader_screen.dart';
import '../share/share_sheet.dart';
import '../theme.dart';
import '../widgets/publication_badge.dart';
import '../widgets/story_text.dart';
import 'clip_layer.dart';

/// One full-screen reel: picture, headline, dek, byline, credits, and the action rail.
class StoryCard extends StatefulWidget {
  const StoryCard({
    super.key,
    required this.story,
    required this.publication,
    required this.active,
    required this.muted,
    required this.onToggleSound,
  });

  final Story story;
  final Publication publication;
  final bool active;
  final bool muted;
  final VoidCallback onToggleSound;

  @override
  State<StoryCard> createState() => _StoryCardState();
}

class _StoryCardState extends State<StoryCard> {
  /// The clip is on screen, so its credit applies rather than the image's.
  bool _clipShowing = false;

  /// The clip could not play; the card falls back to its image.
  bool _clipFailed = false;

  @override
  Widget build(BuildContext context) {
    final StoryCard(:story, :publication, :active, :muted, :onToggleSound) = widget;
    final playsClip = story.hasPlayableClip && !_clipFailed;
    final library = context.watch<LibraryController>();
    final settings = context.watch<SettingsController>().value;
    final liked = library.contains(Shelf.liked, story.id);
    final saved = library.contains(Shelf.saved, story.id);
    final insets = MediaQuery.paddingOf(context);
    final image = story.image;

    void open() => ReaderScreen.open(context, story);

    return GestureDetector(
      onTap: open,
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -300) open();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            ColorFiltered(
              colorFilter: story.isArchive
                  ? const ColorFilter.matrix(_sepia)
                  : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
              child: CachedNetworkImage(
                imageUrl: image.url,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const ColoredBox(color: Brand.ink),
              ),
            )
          else
            const ColoredBox(color: Brand.ink),
          if (playsClip)
            ClipLayer(
              url: story.clip!.url,
              active: active,
              autoplay: settings.autoplay,
              muted: muted,
              onShowing: () => setState(() => _clipShowing = true),
              onFailed: () => setState(() {
                _clipFailed = true;
                _clipShowing = false;
              }),
            ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.16, 0.36, 0.6, 1],
                  colors: [
                    Color(0x6B000000), Color(0x00000000), Color(0x00000000), Color(0x94000000), Color(0xEB000000),
                  ],
                ),
              ),
            ),
          ),
          if (story.isDeepWatch && !playsClip)
            const Center(
              child: CircleAvatar(
                radius: 38,
                backgroundColor: Color(0x6B000000),
                child: Icon(Icons.play_arrow_rounded, size: 46, color: Colors.white),
              ),
            ),
          Positioned(
            top: insets.top + 16,
            right: 16,
            child: PublicationBadge(publication: publication),
          ),
          Positioned(
            left: 20,
            right: 88,
            bottom: insets.bottom + 28,
            child: _StoryText(story: story, publication: publication, showingClip: _clipShowing),
          ),
          Positioned(
            right: 12,
            bottom: insets.bottom + 28,
            child: Column(
              children: [
                if (playsClip) ...[
                  _RailButton(
                    icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    label: muted ? 'Sound off' : 'Sound on',
                    onPressed: onToggleSound,
                  ),
                  const SizedBox(height: 18),
                ],
                _RailButton(
                  icon: liked ? Icons.favorite : Icons.favorite_border,
                  color: liked ? Brand.like : Colors.white,
                  label: liked ? 'Liked' : 'Like',
                  onPressed: () => context.read<LibraryController>().toggle(Shelf.liked, story),
                ),
                const SizedBox(height: 18),
                _RailButton(
                  icon: saved ? Icons.bookmark : Icons.bookmark_border,
                  color: saved ? Brand.save : Colors.white,
                  label: saved ? 'Saved' : 'Save',
                  onPressed: () => context.read<LibraryController>().toggle(Shelf.saved, story),
                ),
                const SizedBox(height: 18),
                _RailButton(icon: Icons.ios_share, label: 'Share', onPressed: () => ShareSheet.show(context, story)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryText extends StatelessWidget {
  const _StoryText({required this.story, required this.publication, required this.showingClip});

  final Story story;
  final Publication publication;
  final bool showingClip;

  @override
  Widget build(BuildContext context) {
    final meta = storyMeta(story);
    final credit = mediaCredit(story, showingClip: showingClip);
    final small = AppText.ui(11, color: Colors.white.withValues(alpha: 0.62), height: 1.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          [publication.name, if (meta.isNotEmpty) meta].join(' · '),
          style: AppText.ui(13, color: Colors.white.withValues(alpha: 0.82)),
        ),
        if (story.isArchive && publication.note != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Brand.archive.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('From the archive · ${publication.note}', style: AppText.ui(12, weight: FontWeight.w500, color: Colors.white)),
          ),
        ],
        const SizedBox(height: 10),
        Text(story.headline, style: AppText.headline(36, color: Colors.white)),
        if (story.dek != null) ...[
          const SizedBox(height: 10),
          Text(
            story.dek!,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppText.ui(14, color: Colors.white.withValues(alpha: 0.86), height: 1.5),
          ),
        ],
        const SizedBox(height: 10),
        Byline(
          authors: story.authors,
          style: AppText.ui(13, color: Colors.white.withValues(alpha: 0.74)),
          nameColor: Colors.white,
        ),
        const SizedBox(height: 8),
        if (credit != null) ...[
          Text(credit, maxLines: 2, overflow: TextOverflow.ellipsis, style: small),
          const SizedBox(height: 3),
        ],
        Text(copyrightLine(story, publication), style: small),
      ],
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({required this.icon, required this.label, required this.onPressed, this.color = Colors.white});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: InkResponse(
          onTap: onPressed,
          radius: 32,
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: Color(0x52000000), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 27),
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: Text(
                  label,
                  style: AppText.ui(12, weight: FontWeight.w500, color: Colors.white)
                      .copyWith(shadows: const [Shadow(blurRadius: 4, color: Color(0x99000000))]),
                ),
              ),
            ],
          ),
        ),
      );
}

const _sepia = <double>[
  0.55, 0.43, 0.10, 0, 0,
  0.45, 0.50, 0.09, 0, 0,
  0.34, 0.38, 0.08, 0, 0,
  0, 0, 0, 1, 0,
];
