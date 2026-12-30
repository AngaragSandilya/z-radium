import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../models/settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._store) : _settings = Settings.fromJson(_store.readMap(StoreKeys.settings));

  final LocalStore _store;
  Settings _settings;

  Settings get value => _settings;

  void update(Settings Function(Settings current) change) {
    _settings = change(_settings);
    _store.write(StoreKeys.settings, _settings.toJson());
    notifyListeners();
  }

  void replace(Settings settings) => update((_) => settings);
}
