import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Debounces incoming events by [duration] before applying `restartable()`
/// latest-wins execution (cancelling stale timers and in-flight requests).
EventTransformer<E> debounceRestartable<E>(Duration duration) {
  return (events, mapper) {
    final debounced = _debounceStream(events, duration);
    return restartable<E>()(debounced, mapper);
  };
}

Stream<T> _debounceStream<T>(Stream<T> source, Duration duration) {
  if (duration == Duration.zero) {
    return source;
  }
  late StreamController<T> controller;
  StreamSubscription<T>? subscription;
  Timer? timer;

  controller = StreamController<T>(
    onListen: () {
      subscription = source.listen(
        (event) {
          timer?.cancel();
          timer = Timer(duration, () {
            if (!controller.isClosed) {
              controller.add(event);
            }
          });
        },
        onError: controller.addError,
        onDone: () {
          timer?.cancel();
          unawaited(controller.close());
        },
      );
    },
    onCancel: () {
      timer?.cancel();
      return subscription?.cancel();
    },
  );
  return controller.stream;
}
