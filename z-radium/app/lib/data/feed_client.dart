import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/publication.dart';
import '../models/story.dart';
import 'local_store.dart';

/// The published feed: every publication and the stories collected from them.
class FeedSnapshot {
  const FeedSnapshot({required this.publications, required this.stories});

  final List<Publication> publications;
  final List<Story> stories;

  static const empty = FeedSnapshot(publications: [], stories: []);

  factory FeedSnapshot.fromJson(Map<String, dynamic> json) => FeedSnapshot(
        publications: [
          for (final entry in json['sources'] as List? ?? const [])
            Publication.fromJson(entry as Map<String, dynamic>),
        ],
        stories: [
          for (final entry in json['stories'] as List? ?? const []) Story.fromJson(entry as Map<String, dynamic>),
        ],
      );
}

/// Downloads feed.json and keeps the last good copy for offline starts.
class FeedClient {
  FeedClient(this._store, {http.Client? client}) : _client = client ?? http.Client();

  final LocalStore _store;
  final http.Client _client;

  FeedSnapshot cached() {
    final json = _store.readMap(StoreKeys.feedCache);
    return json.isEmpty ? FeedSnapshot.empty : FeedSnapshot.fromJson(json);
  }

  /// Fetches the latest feed. Returns null when offline or unconfigured.
  Future<FeedSnapshot?> fetch() async {
    if (!AppConfig.hasFeed) return null;
    try {
      final response = await _client
          .get(Uri.parse(AppConfig.feedUrl), headers: {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      await _store.write(StoreKeys.feedCache, json);
      return FeedSnapshot.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}
