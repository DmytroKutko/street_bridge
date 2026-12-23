import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/analytics/analytics_mode.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockFirebaseAnalytics extends Mock implements FirebaseAnalytics;

void main() {
  late _MockFirebaseAnalytics firebase;

  setUp(() {
    firebase = _MockFirebaseAnalytics();
    when(() => firebase.setAnalyticsCollectionEnabled(any()))
        .thenAnswer((_) async {});
    when(
      () => firebase.logEvent(
        name: any(named: 'name'),
        parameters: any(named: 'parameters'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => firebase.logScreenView(
        screenName: any(named: 'screenName'),
        parameters: any(named: 'parameters'),
      ),
    ).thenAnswer((_) async {});
  });

  FirebaseAnalyticsService build(AnalyticsMode mode, {bool isWeb = false}) =>
      FirebaseAnalyticsService(
        Talker(settings: TalkerSettings(enabled: false)),
        mode: mode,
        isWeb: isWeb,
        clientOverride: firebase,
      );

  test('should turn collection on once, before the first event', () async {
    final service = build(AnalyticsMode.enabled);

    await Future.wait([
      service.logEvent('invite_sent'),
      service.logScreenView('main_menu'),
    ]);

    verifyInOrder([
      () => firebase.setAnalyticsCollectionEnabled(true),
      () => firebase.logEvent(name: 'invite_sent'),
      () => firebase.logScreenView(screenName: 'main_menu'),
    ]);
    verifyNoMoreInteractions(firebase);
  });

  test(
    'should turn native collection off and send nothing when disabled',
    () async {
      final service = build(AnalyticsMode.disabled);

      await service.logEvent('invite_sent');
      await service.logScreenView('main_menu');

      verify(() => firebase.setAnalyticsCollectionEnabled(false)).called(1);
      verifyNoMoreInteractions(firebase);
    },
  );

  test('should never touch the web SDK when disabled', () async {
    await build(AnalyticsMode.disabled, isWeb: true).logEvent('invite_sent');

    verifyZeroInteractions(firebase);
  });

  test('should mark every event in debug mode', () async {
    final service = build(AnalyticsMode.debug);

    await service.logEvent('login', parameters: {'method': 'google'});
    await service.logScreenView('main_menu');

    verify(
      () => firebase.logEvent(
        name: 'login',
        parameters: {'method': 'google', 'debug_mode': 1},
      ),
    ).called(1);
    verify(
      () => firebase.logScreenView(
        screenName: 'main_menu',
        parameters: {'debug_mode': 1},
      ),
    ).called(1);
  });

  test('should swallow SDK errors', () async {
    when(() => firebase.setAnalyticsCollectionEnabled(any()))
        .thenThrow(StateError('no plugin'));
    when(
      () => firebase.logEvent(
        name: any(named: 'name'),
        parameters: any(named: 'parameters'),
      ),
    ).thenAnswer((_) async => throw StateError('blocked'));

    await expectLater(
      build(AnalyticsMode.enabled).logEvent('invite_sent'),
      completes,
    );
  });

  test('should hide the hash route from web events', () {
    final config =
        webAnalyticsOptions(
              Uri.parse('https://host.example/street_bridge/?a=1#/table/t-1'),
              isDebug: false,
            )['config']
            as Map<String, dynamic>;

    expect(config['page_location'], 'https://host.example/street_bridge/');
    expect(config['send_page_view'], isFalse);
    expect(config.containsKey('debug_mode'), isFalse);
  });
}
