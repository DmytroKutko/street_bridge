import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/localization/app_locales.dart';

void main() {
  group('AppLanguage', () {
    test('should decode persisted names and default to system', () {
      expect(AppLanguage.fromName('uk'), AppLanguage.uk);
      expect(AppLanguage.fromName('en'), AppLanguage.en);
      expect(AppLanguage.fromName('de'), AppLanguage.system);
      expect(AppLanguage.fromName(null), AppLanguage.system);
    });

    test('should offer only concrete languages and map active locales', () {
      expect(AppLanguage.pickable, const [AppLanguage.en, AppLanguage.uk]);
      expect(AppLanguage.fromLanguageCode('uk'), AppLanguage.uk);
      expect(AppLanguage.fromLanguageCode('en'), AppLanguage.en);
      expect(AppLanguage.fromLanguageCode('de'), AppLanguage.en);
    });

    test('should force a locale only for explicit choices', () {
      expect(AppLocales.forcedLocale(AppLanguage.system), isNull);
      expect(AppLocales.forcedLocale(AppLanguage.en), const Locale('en'));
      expect(AppLocales.forcedLocale(AppLanguage.uk), const Locale('uk'));
      expect(AppLocales.supported, const [Locale('en'), Locale('uk')]);
    });
  });
}
