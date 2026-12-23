import 'dart:async';
import 'dart:ui' show ErrorCallback;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/crash/crash_reporting_hooks.dart';
import 'package:street_bridge/core/crash/crash_reporting_service.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/logging/app_logger.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _FakeService implements CrashReportingService {
  final List<Object> fatals = [];
  final List<({Object error, StackTrace? stack, String? reason})> nonFatals =
      [];
  final List<String> screens = [];

  @override
  bool get isEnabled => true;

  @override
  Future<void> recordFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async => fatals.add(error);

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async => nonFatals.add((error: error, stack: stackTrace, reason: reason));

  @override
  bool wasLastFatal(Object error) =>
      fatals.isNotEmpty && identical(fatals.last, error);

  @override
  Future<void> setScreen(String routePattern) async =>
      screens.add(routePattern);
}

class _ThrowingBloc extends Bloc<String, int> {
  _ThrowingBloc() : super(0) {
    on<String>((event, emit) => throw StateError(event));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeService service;
  late Talker talker;
  late FlutterExceptionHandler? flutterHandler;
  late ErrorCallback? platformHandler;

  setUp(() {
    flutterHandler = FlutterError.onError;
    platformHandler = PlatformDispatcher.instance.onError;
    service = _FakeService();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
  });

  tearDown(() {
    FlutterError.onError = flutterHandler;
    PlatformDispatcher.instance.onError = platformHandler;
  });

  test('should leave the handlers untouched when reporting is off', () {
    installCrashReporting(const NoopCrashReportingService(), talker);

    expect(FlutterError.onError, same(flutterHandler));
    expect(PlatformDispatcher.instance.onError, same(platformHandler));
  });

  test('should record Flutter errors and keep the previous handler', () {
    final printed = <Object>[];
    FlutterError.onError = (details) => printed.add(details.exception);
    installCrashReporting(service, talker);
    final crash = StateError('build');
    final silent = StateError('image');

    FlutterError.onError!(FlutterErrorDetails(exception: crash));
    FlutterError.onError!(FlutterErrorDetails(exception: silent, silent: true));

    expect(printed, [crash, silent]);
    expect(service.fatals, [crash]);
  });

  test('should record uncaught errors and let the engine print them', () {
    PlatformDispatcher.instance.onError = null;
    installCrashReporting(service, talker);
    final crash = StateError('async');

    final handled = PlatformDispatcher.instance.onError!(
      crash,
      StackTrace.empty,
    );

    expect(service.fatals, [crash]);
    expect(handled, isFalse);
  });

  test('should forward only unexpected handled errors', () {
    installCrashReporting(service, talker);
    final stack = StackTrace.current;
    const failure = CacheException('disk');

    talker
      ..handle(const NetworkException('offline'), stack, 'load')
      ..warning('just a warning')
      ..handle(failure, stack, '[Repo] save failed')
      ..handle(ArgumentError('bug'), stack, '[Repo] parse');

    expect(service.nonFatals, hasLength(2));
    expect(service.nonFatals.first, (
      error: failure,
      stack: stack,
      reason: '[Repo] save failed',
    ));
  });

  test('should report an error message with the stack of its caller', () {
    installCrashReporting(service, talker);

    talker.error('[Realtime] giving up');

    final report = service.nonFatals.single;
    expect(report.error, '[Realtime] giving up');
    expect(
      report.stack.toString().split('\n').first,
      contains('crash_reporting_hooks_test.dart'),
    );
  });

  test('should not report a rethrown BLoC error as a non-fatal too', () async {
    final previousObserver = Bloc.observer;
    addTearDown(() => Bloc.observer = previousObserver);
    installBlocObserver(talker);
    installCrashReporting(service, talker);
    final logged = StateError('logged only');

    talker.error('SomeBloc', logged, StackTrace.current);
    // The zone stands in for the platform handler of a real app.
    await runZonedGuarded(() async {
      final bloc = _ThrowingBloc()..add('handler bug');
      await Future<void>.delayed(const Duration(milliseconds: 1));
      await bloc.close();
    }, (error, stack) => unawaited(service.recordFatal(error, stack)));

    expect(service.fatals, hasLength(1));
    expect(service.nonFatals.map((r) => r.error), [logged]);
  });

  testWidgets('should track the route pattern without IDs', (tester) async {
    final router = GoRouter(
      initialLocation: '/menu',
      routes: [
        for (final path in ['/menu', '/table/:tableId'])
          GoRoute(path: path, builder: (_, _) => const SizedBox.shrink()),
      ],
    );
    addTearDown(router.dispose);
    trackCrashScreen(service, router);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: WidgetsApp.router(
          color: const Color(0xFF000000),
          routerConfig: router,
        ),
      ),
    );
    router.go('/table/secret-id');
    await tester.pumpAndSettle();
    router.go('/table/other-id');
    await tester.pumpAndSettle();

    expect(service.screens, ['/menu', '/table/:tableId']);
  });
}
