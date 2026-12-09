/// Typed GoRouter route paths for Street Bridge MVP.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String menu = '/menu';
  static const String tablePattern = '/table/:tableId';
  static const String history = '/history';

  static String table(String tableId) => '/table/$tableId';
}
