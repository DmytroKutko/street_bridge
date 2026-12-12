import 'dart:async';

import 'package:street_bridge/bootstrap.dart';
import 'package:street_bridge/core/config/app_flavor.dart';

/// Default entrypoint for plain `flutter run`; defaults to the local `dev` flavor.
void main() {
  unawaited(bootstrap(AppFlavor.dev));
}
