import 'package:flutter/widgets.dart';
import 'package:street_bridge/core/localization/app_language.dart';

/// Locale configuration shared by `bootstrap` and the root app widget.
abstract final class AppLocales {
  static const Locale en = Locale('en');
  static const Locale uk = Locale('uk');

  static const List<Locale> supported = [en, uk];
  static const Locale fallback = en;
  static const String translationsPath = 'assets/translations';

  /// Locale explicitly forced by [language], or `null` when it follows the
  /// device locale (resolved by `easy_localization` against [supported]).
  static Locale? forcedLocale(AppLanguage language) {
    final code = language.languageCode;
    return code == null ? null : Locale(code);
  }
}
