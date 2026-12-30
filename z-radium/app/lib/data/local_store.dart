import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Key–value storage for JSON documents kept on the device.
class LocalStore {
  LocalStore(this._preferences);

  final SharedPreferences _preferences;

  static Future<LocalStore> open() async => LocalStore(await SharedPreferences.getInstance());

  Object? read(String key) {
    final raw = _preferences.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Map<String, dynamic> readMap(String key) {
    final value = read(key);
    return value is Map<String, dynamic> ? value : <String, dynamic>{};
  }

  List<dynamic> readList(String key) {
    final value = read(key);
    return value is List ? value : const [];
  }

  Future<void> write(String key, Object value) => _preferences.setString(key, jsonEncode(value));
}

abstract final class StoreKeys {
  static const settings = 'settings';
  static const library = 'library';
  static const publications = 'publications';
  static const feedState = 'feed_state';
  static const feedCache = 'feed_cache';
}
