/// Typed GoRouter route paths for Street Bridge MVP.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String menu = '/menu';
  static const String tablePattern = '/table/:tableId';

  /// Nested under [menu], so back returns to the menu that stays alive below.
  static const String rules = '$menu/$rulesSegment';
  static const String rulesSegment = 'rules';
  static const String history = '/history';
  static const String account = '/account';
  static const String nickname = '/account/nickname';

  static String table(String tableId) => '/table/$tableId';
}
