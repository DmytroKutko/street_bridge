import 'package:easy_localization/easy_localization.dart';
import 'package:street_bridge/core/error/failure_message_key.dart';
import 'package:street_bridge/core/error/failures.dart';

/// Localized, user-facing text for [failure] (never the raw backend message).
String failureMessage(Failure? failure) => failureMessageKey(failure).tr();
