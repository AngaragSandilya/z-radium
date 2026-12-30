import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../models/story.dart';
import '../../state/library_controller.dart';
import '../../state/publications_controller.dart';
import '../share/share_sheet.dart';
import '../theme.dart';
import 'reader_preloader.dart';

/// The publisher's own page, full screen, with no address bar.
///
/// Opening a story saves it; swiping in from the left edge returns to the feed.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.story});

  final Story story;

  static Future<void> open(BuildContext context, Story story) {
    context.read<LibraryController>().add(Shelf.saved, story);
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => ReaderScreen(story: story),
        transitionsBuilder: (_, animation, __, child) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic))
              .animate(animation),
          child: child,
        ),
      ),
    );
  }

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  double _edgeDrag = 0;

  @override
  void initState() {
    super.initState();
    final preloaded = ReaderPreloader.instance.take(widget.story);
    _controller = preloaded ?? createReaderController();
    _controller.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (value) {
          if (mounted) setState(() => _progress = value / 100);
        },
        onPageFinished: (_) => _restorePosition(),
      ),
    );
    if (preloaded == null) {
      _controller.loadRequest(Uri.parse(widget.story.url));
    } else {
      _progress = 1;
      _restorePosition();
    }
  }

  Future<void> _restorePosition() async {
    final offset = context.read<LibraryController>().positionFor(widget.story.url);
    if (offset == null || offset <= 0) return;
    await _controller.runJavaScript('window.scrollTo(0, ${offset.round()});');
  }

  Future<void> _rememberPosition() async {
    final library = context.read<LibraryController>();
    try {
      final result = await _controller.runJavaScriptReturningResult('window.scrollY');
      final offset = double.tryParse(result.toString());
      if (offset != null) library.rememberPosition(widget.story.url, offset);
    } on Exception {
      // The page may not have finished loading; nothing to remember.
    }
  }

  Future<void> _close() async {
    await _rememberPosition();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final publication = context.watch<PublicationsController>().byId(story.publicationId);
    final saved = context.watch<LibraryController>().contains(Shelf.saved, story.id);
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  _ReaderBar(
                    masthead: publication?.name ?? story.domain,
                    domain: story.domain,
                    saved: saved,
                    onBack: _close,
                    onShare: () => ShareSheet.show(context, story),
                    onToggleSave: () => context.read<LibraryController>().toggle(Shelf.saved, story),
                  ),
                  if (_progress < 1)
                    LinearProgressIndicator(value: _progress, minHeight: 2, color: scheme.primary)
                  else
                    Divider(height: 2, thickness: 1, color: scheme.outlineVariant),
                  Expanded(child: WebViewWidget(controller: _controller)),
                ],
              ),
              Positioned(
                left: 0,
                top: 60,
                bottom: 0,
                width: 24,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (_) => _edgeDrag = 0,
                  onHorizontalDragUpdate: (details) => _edgeDrag += details.delta.dx,
                  onHorizontalDragEnd: (details) {
                    if (_edgeDrag > 60 || (details.primaryVelocity ?? 0) > 400) _close();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReaderBar extends StatelessWidget {
  const _ReaderBar({
    required this.masthead,
    required this.domain,
    required this.saved,
    required this.onBack,
    required this.onShare,
    required this.onToggleSave,
  });

  final String masthead;
  final String domain;
  final bool saved;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 58,
      child: Row(
        children: [
          IconButton(tooltip: 'Back to feed', onPressed: onBack, icon: const Icon(Icons.arrow_back_ios_new, size: 20)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  masthead.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.ui(12, weight: FontWeight.w600).copyWith(letterSpacing: 1.6),
                ),
                Text(domain, maxLines: 1, style: AppText.ui(12, color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton(tooltip: 'Share', onPressed: onShare, icon: const Icon(Icons.ios_share, size: 22)),
          IconButton(
            tooltip: saved ? 'Saved' : 'Save',
            onPressed: onToggleSave,
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: saved ? Brand.save : null),
          ),
        ],
      ),
    );
  }
}
