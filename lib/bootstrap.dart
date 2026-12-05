import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/config/app_flavor.dart';

Future<void> bootstrap(AppFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment(flavor);
  runApp(StreetBridgeApp(config: config));
}
