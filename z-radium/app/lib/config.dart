/// Build-time configuration, supplied with --dart-define.
abstract final class AppConfig {
  /// Address of the published feed.json, for example
  /// https://<user>.github.io/<repository>/feed.json
  static const feedUrl = String.fromEnvironment('FEED_URL');

  static const appName = 'Z-Radium';

  /// Prefix for exported files: zradium_saved_2026-11-28_0945-IST.json
  static const fileSlug = 'zradium';

  static bool get hasFeed => feedUrl.isNotEmpty;
}
