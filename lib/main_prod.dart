import 'dart:async';

import 'package:street_bridge/bootstrap.dart';
import 'package:street_bridge/core/config/app_flavor.dart';

void main() {
  unawaited(bootstrap(AppFlavor.prod));
}
