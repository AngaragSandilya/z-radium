import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Plays a deep watch's clip behind its card while the card is on screen.
///
/// Reports when the clip is showing, and when it fails so the card can fall
/// back to its image.
class ClipLayer extends StatefulWidget {
  const ClipLayer({
    super.key,
    required this.url,
    required this.active,
    required this.autoplay,
    required this.muted,
    required this.onShowing,
    required this.onFailed,
  });

  final String url;
  final bool active;
  final bool autoplay;
  final bool muted;
  final VoidCallback onShowing;
  final VoidCallback onFailed;

  @override
  State<ClipLayer> createState() => _ClipLayerState();
}

class _ClipLayerState extends State<ClipLayer> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  bool? _playRequest;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..setLooping(true)
      ..addListener(_watchForErrors)
      ..initialize().then(
        (_) {
          if (!mounted) return;
          setState(() => _ready = true);
          widget.onShowing();
          _sync();
        },
        onError: (Object _) => _fail(),
      );
  }

  @override
  void didUpdateWidget(ClipLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _playRequest = null;
    _sync();
  }

  void _watchForErrors() {
    if (_controller.value.hasError) _fail();
  }

  void _fail() {
    if (!mounted || _failed) return;
    setState(() => _failed = true);
    widget.onFailed();
  }

  bool get _shouldPlay => widget.active && (_playRequest ?? widget.autoplay);

  void _sync() {
    if (!_ready || _failed) return;
    _controller.setVolume(widget.muted ? 0 : 1);
    if (_shouldPlay && !_controller.value.isPlaying) {
      _controller.play().catchError((Object _) {
        // Playback with sound can be refused; fall back to silent playback.
        _controller
          ..setVolume(0)
          ..play();
      });
    } else if (!_shouldPlay && _controller.value.isPlaying) {
      _controller.pause();
    }
  }

  void _togglePlayback() {
    setState(() => _playRequest = !_shouldPlay);
    _sync();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_watchForErrors)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _failed) return const SizedBox.shrink();
    return GestureDetector(
      onLongPress: _togglePlayback,
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: _controller.value.size.width,
          height: _controller.value.size.height,
          child: VideoPlayer(_controller),
        ),
      ),
    );
  }
}
