import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/story.dart';
import '../../state/publications_controller.dart';
import '../theme.dart';
import '../widgets/story_text.dart';

/// Shares a story as an image of its card, with the link as the caption.
///
/// The image carries the story and its credits: no app name.
class ShareSheet extends StatefulWidget {
  const ShareSheet({super.key, required this.story});

  final Story story;

  static Future<void> show(BuildContext context, Story story) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => ShareSheet(story: story),
      );

  @override
  State<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<ShareSheet> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final render = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = await getTemporaryDirectory();
      final path = '${directory.path}/story-${widget.story.id}.png';
      await File(path).writeAsBytes(bytes!.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(text: '${widget.story.headline}\n${widget.story.url}', files: [XFile(path, mimeType: 'image/png')]),
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(key: _boundary, child: ShareCard(story: widget.story)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: const Icon(Icons.ios_share),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
      );
}

/// The image that is shared: the story's picture, headline, dek, byline, and credits.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.story});

  final Story story;

  @override
  Widget build(BuildContext context) {
    final image = story.image;
    final publication = context.read<PublicationsController>().byId(story.publicationId);
    final credit = mediaCredit(story, showingClip: false);
    final small = AppText.ui(10, color: Colors.white.withValues(alpha: 0.62), height: 1.4);
    return AspectRatio(
      aspectRatio: 9 / 14,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              CachedNetworkImage(imageUrl: image.url, fit: BoxFit.cover)
            else
              const ColoredBox(color: Brand.ink),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1],
                  colors: [Color(0x00000000), Color(0xE6000000)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(story.headline, style: AppText.headline(30, color: Colors.white)),
                  if (story.dek != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      story.dek!,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.ui(13, color: Colors.white.withValues(alpha: 0.86), height: 1.45),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Byline(
                    authors: story.authors,
                    style: AppText.ui(12, color: Colors.white.withValues(alpha: 0.75)),
                    nameColor: Colors.white,
                    maxLines: null,
                  ),
                  const SizedBox(height: 8),
                  if (credit != null) ...[
                    Text(credit, style: small),
                    const SizedBox(height: 3),
                  ],
                  if (publication != null) Text(copyrightLine(story, publication), style: small),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
