import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/presentation/screens/game_table_screen.dart';

void main() {
  group('tableClosedToastKey', () {
    test('should report a host close when the host closed the table', () {
      expect(
        tableClosedToastKey('host_closed'),
        'main_menu.table_closed_notice',
      );
    });

    test('should report a host close when the host left the table', () {
      expect(tableClosedToastKey('host_left'), 'main_menu.table_closed_notice');
    });

    test('should report a disconnect when the host dropped', () {
      expect(
        tableClosedToastKey('host_disconnected'),
        'pause.host_closed_toast',
      );
    });

    test('should report a disconnect when the reason is unknown', () {
      expect(tableClosedToastKey(null), 'pause.host_closed_toast');
    });
  });
}
