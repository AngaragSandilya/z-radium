import 'package:flutter/painting.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../models/story.dart';

/// Starts loading the story on screen so the reader opens instantly.
class ReaderPreloader {
  ReaderPreloader._();

  static final instance = ReaderPreloader._();

  String? _url;
  WebViewController? _controller;

  void prepare(Story story) {
    if (_url == story.url) return;
    _url = story.url;
    _controller = createReaderController()..loadRequest(Uri.parse(story.url));
  }

  /// Hands over the preloaded controller if it belongs to [story].
  WebViewController? take(Story story) {
    if (_url != story.url) return null;
    final controller = _controller;
    _url = null;
    _controller = null;
    return controller;
  }
}

WebViewController createReaderController() => WebViewController()
  ..setJavaScriptMode(JavaScriptMode.unrestricted)
  ..setBackgroundColor(const Color(0xFFFFFFFF));
