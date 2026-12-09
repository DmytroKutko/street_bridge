import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:talker_bloc_logger/talker_bloc_logger.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Creates the shared application [Talker] logger instance.
Talker createAppTalker() {
  return TalkerFlutter.init(settings: TalkerSettings());
}

/// Installs [TalkerBlocObserver] on [Bloc.observer] for clean BLoC diagnostics.
void installBlocObserver(Talker talker) {
  Bloc.observer = TalkerBlocObserver(
    talker: talker,
    settings: const TalkerBlocLoggerSettings(
      printEventFullData: false,
      printStateFullData: false,
    ),
  );
}
