/// UI language. [system] means no explicit choice yet: the app follows the
/// device locale (Ukrainian devices get [uk], everything else [en]). Only
/// [pickable] languages are offered in Options.
enum AppLanguage {
  system,
  en,
  uk;

  /// Language code forced by this choice, or `null` to follow the device.
  String? get languageCode => switch (this) {
    AppLanguage.system => null,
    AppLanguage.en => 'en',
    AppLanguage.uk => 'uk',
  };

  /// Concrete languages offered by the Options language picker.
  static const List<AppLanguage> pickable = [en, uk];

  /// Concrete language matching an active locale [languageCode] (fallback
  /// [en]).
  static AppLanguage fromLanguageCode(String languageCode) =>
      languageCode == uk.name ? uk : en;

  /// Decodes a persisted [name], falling back to [system] for unknown values.
  static AppLanguage fromName(Object? raw) => AppLanguage.values.firstWhere(
    (language) => language.name == raw?.toString(),
    orElse: () => AppLanguage.system,
  );
}
