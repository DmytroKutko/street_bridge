import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Web-safe abstraction for offloading CPU-heavy pure-Dart callbacks (`> 8 ms`).
///
/// Wraps Flutter's [compute] so native targets execute on a background isolate
/// while Web falls back safely and unit tests inject a synchronous fake.
abstract interface class ComputeRunner {
  Future<R> run<Q, R>(ComputeCallback<Q, R> callback, Q message);
}

/// Production [ComputeRunner] delegating directly to Flutter's [compute].
@LazySingleton(as: ComputeRunner)
final class FlutterComputeRunner implements ComputeRunner {
  const FlutterComputeRunner();

  @override
  Future<R> run<Q, R>(ComputeCallback<Q, R> callback, Q message) {
    return compute(callback, message);
  }
}
