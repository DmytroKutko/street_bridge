import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/domain/usecases/get_match_history_use_case.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_bloc.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_event.dart';
import 'package:street_bridge/features/history/presentation/screens/match_history_screen.dart';

class _MockGetMatchHistoryUseCase extends Mock
    implements GetMatchHistoryUseCase;

final class _RealEnAssetLoader extends AssetLoader {
  const _RealEnAssetLoader(this.translations);

  final Map<String, dynamic> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return translations;
  }
}

void main() {
  late _MockGetMatchHistoryUseCase getMatchHistory;

  final records = <MatchHistoryRecord>[
    MatchHistoryRecord(
      id: 'hist-2',
      tableId: 'table-1',
      matchId: 'match-2',
      matchNumber: 2,
      endReason: 'instant_negative_win',
      finishedAt: DateTime.utc(2026, 12, 9, 12, 30),
      players: const [
        MatchHistoryPlayerSummary(
          seatIndex: 0,
          userId: 'uid-1',
          displayName: 'Guest_7479',
          finalMatchScore: -135,
          tableLossesAfter: 0,
          isWinner: true,
          isLoser: false,
        ),
        MatchHistoryPlayerSummary(
          seatIndex: 1,
          userId: 'uid-2',
          displayName: 'Guest_5305',
          finalMatchScore: 60,
          tableLossesAfter: 1,
          isWinner: false,
          isLoser: true,
        ),
      ],
    ),
    MatchHistoryRecord(
      id: 'hist-1',
      tableId: 'table-1',
      matchId: 'match-1',
      matchNumber: 1,
      endReason: 'score_over_limit',
      finishedAt: DateTime.utc(2026, 12, 9, 11, 15),
      players: const [
        MatchHistoryPlayerSummary(
          seatIndex: 0,
          userId: 'uid-1',
          displayName: 'Guest_7479',
          finalMatchScore: 45,
          tableLossesAfter: 0,
          isWinner: true,
          isLoser: false,
        ),
        MatchHistoryPlayerSummary(
          seatIndex: 1,
          userId: 'uid-2',
          displayName: 'Guest_5305',
          finalMatchScore: 140,
          tableLossesAfter: 1,
          isWinner: false,
          isLoser: true,
        ),
      ],
    ),
  ];

  late Map<String, dynamic> enTranslations;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    enTranslations = jsonDecode(
      File('assets/translations/en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    getMatchHistory = _MockGetMatchHistoryUseCase();
  });

  Widget buildSubject(HistoryBloc bloc) {
    return EasyLocalization(
      supportedLocales: const [Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      assetLoader: _RealEnAssetLoader(enTranslations),
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: BlocProvider<HistoryBloc>.value(
            value: bloc,
            child: const MatchHistoryScreen(),
          ),
        ),
      ),
    );
  }

  group('MatchHistoryScreen', () {
    testWidgets('renders empty state when user has no completed matches', (
      tester,
    ) async {
      when(() => getMatchHistory(any()))
          .thenAnswer((_) async => const Right(<MatchHistoryRecord>[]));

      final bloc = HistoryBloc(getMatchHistory)..add(const HistoryLoaded());
      addTearDown(bloc.close);

      await tester.pumpWidget(buildSubject(bloc));
      await tester.pumpAndSettle();

      expect(find.text('History is Empty'), findsOneWidget);
      expect(
        find.text(
          'No completed matches yet.\n'
          'Finish a match (±125 points) to see it recorded here.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders scrollable match list without overflow on narrow 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        when(() => getMatchHistory(any()))
            .thenAnswer((_) async => Right(records));

        final bloc = HistoryBloc(getMatchHistory)..add(const HistoryLoaded());
        addTearDown(bloc.close);

        await tester.pumpWidget(buildSubject(bloc));
        await tester.pumpAndSettle();

        expect(find.text('Match History'), findsOneWidget);
        expect(find.text('Match #2'), findsOneWidget);
        expect(find.text('Match #1'), findsOneWidget);
        expect(find.text('Guest_7479'), findsNWidgets(2));
        expect(find.text('Guest_5305'), findsNWidgets(2));
        expect(find.text('WIN'), findsNWidgets(2));
        expect(find.text('LOSS'), findsNWidgets(2));
        expect(find.text('-135 pts'), findsOneWidget);
        expect(find.text('140 pts'), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders error state with retry button when loading fails', (
      tester,
    ) async {
      when(() => getMatchHistory(any()))
          .thenAnswer((_) async => const Left(NetworkFailure('Offline')));

      final bloc = HistoryBloc(getMatchHistory)..add(const HistoryLoaded());
      addTearDown(bloc.close);

      await tester.pumpWidget(buildSubject(bloc));
      await tester.pumpAndSettle();

      // Raw failure messages are never shown; the code maps to a translation.
      expect(find.text('Network connection unavailable.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
