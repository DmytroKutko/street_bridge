import 'dart:async';

import 'package:flutter/widgets.dart';

/// Reports when the app moves to the background and back.
abstract interface class AppLifecycleService {
  /// Emits `false` when the app is backgrounded and `true` when it returns.
  Stream<bool> watchForeground();

  void dispose();
}

/// [AppLifecycleService] backed by Flutter's [AppLifecycleListener].
final class FlutterAppLifecycleService implements AppLifecycleService {
  FlutterAppLifecycleService() {
    _listener = AppLifecycleListener(
      onPause: () => _foreground.add(false),
      onResume: () => _foreground.add(true),
    );
  }

  late final AppLifecycleListener _listener;
  final _foreground = StreamController<bool>.broadcast();

  @override
  Stream<bool> watchForeground() => _foreground.stream;

  @override
  void dispose() {
    _listener.dispose();
    unawaited(_foreground.close());
  }
}
