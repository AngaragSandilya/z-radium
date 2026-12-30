import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/feed_client.dart';
import 'data/local_store.dart';
import 'state/feed_controller.dart';
import 'state/library_controller.dart';
import 'state/publications_controller.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await LocalStore.open();
  final settings = SettingsController(store);
  final publications = PublicationsController(store);
  final library = LibraryController(store);
  final feed = FeedController(
    store: store,
    client: FeedClient(store),
    settings: settings,
    publications: publications,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: publications),
        ChangeNotifierProvider.value(value: library),
        ChangeNotifierProvider.value(value: feed),
      ],
      child: const ZRadiumApp(),
    ),
  );
}
