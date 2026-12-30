import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'state/feed_controller.dart';
import 'state/settings_controller.dart';
import 'ui/feed/feed_screen.dart';
import 'ui/theme.dart';

class ZRadiumApp extends StatefulWidget {
  const ZRadiumApp({super.key});

  @override
  State<ZRadiumApp> createState() => _ZRadiumAppState();
}

class _ZRadiumAppState extends State<ZRadiumApp> {
  /// Time away after which returning to the app reshuffles the feed.
  static const _awayThreshold = Duration(seconds: 30);

  late final AppLifecycleListener _lifecycle;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  List<ConnectivityResult>? _lastNetwork;
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _hiddenAt = DateTime.now(),
      onShow: _onReturn,
    );
    _connectivity = Connectivity().onConnectivityChanged.listen(_onNetworkChange);
  }

  void _onReturn() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt != null && DateTime.now().difference(hiddenAt) >= _awayThreshold) {
      context.read<FeedController>()
        ..reshuffle()
        ..refresh();
    }
  }

  void _onNetworkChange(List<ConnectivityResult> network) {
    final previous = _lastNetwork;
    _lastNetwork = network;
    if (previous == null || _sameNetwork(previous, network)) return;
    context.read<FeedController>().reshuffle();
  }

  bool _sameNetwork(List<ConnectivityResult> a, List<ConnectivityResult> b) =>
      a.length == b.length && a.toSet().containsAll(b);

  @override
  void dispose() {
    _lifecycle.dispose();
    _connectivity?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsController, ThemeMode>((controller) => controller.value.themeMode);
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: themeMode,
      home: const FeedScreen(),
    );
  }
}
