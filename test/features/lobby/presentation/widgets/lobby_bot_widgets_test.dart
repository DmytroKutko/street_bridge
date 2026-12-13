import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/add_bot_button.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/lobby_player_row.dart';

import '../../../../helpers/file_translations_loader.dart';

final _botSeat = SeatedPlayer(
  seatIndex: 2,
  userId: 'bot:1234',
  displayName: 'Bot_1234',
  isHost: false,
  tableLosses: 0,
  isConnected: true,
  joinedAt: DateTime.utc(2026, 12, 8),
  isBot: true,
);

Finder _byIdentifier(String id) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.identifier == id,
);

Widget _host(Widget child) => localizedTestApp(
  child: Scaffold(
    body: Center(child: SizedBox(width: 380, child: child)),
  ),
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  group('LobbyPlayerRow for a bot', () {
    testWidgets('should show the robot icon and Remove for the host', (
      tester,
    ) async {
      var removed = 0;
      await tester.pumpWidget(
        _host(
          LobbyPlayerRow(
            player: _botSeat,
            isCurrentUser: false,
            canKick: true,
            onKick: () => removed++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(_byIdentifier('lobby_bot_row_2'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('bot_icon')), findsOneWidget);
      expect(find.text('Bot_1234'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pump();
      expect(removed, 1);
      expect(_byIdentifier('lobby_kick_player_2'), findsOneWidget);
    });

    testWidgets('should be read-only for guests and never marked as you', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          LobbyPlayerRow(
            player: _botSeat,
            isCurrentUser: true,
            showReadyBadge: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('bot_icon')), findsOneWidget);
      expect(find.text('Remove'), findsNothing);
      expect(find.text('YOU'), findsNothing);
      expect(find.text('BOT'), findsOneWidget);
    });
  });

  group('AddBotButton', () {
    testWidgets('should add a bot when an opponent slot is open', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(AddBotButton(isEnabled: true, onPressed: () => taps++)),
      );
      await tester.pumpAndSettle();

      expect(_byIdentifier('lobby_add_bot_button'), findsOneWidget);
      await tester.tap(find.text('Add Bot'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('should ignore taps while disabled', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(AddBotButton(isEnabled: false, onPressed: () => taps++)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Bot'), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);
    });
  });
}
