/// Client mirror of the server nickname rules (`profiles/domain/entities/
/// nickname.ts`): 3–16 latin letters, digits or `_`, and the `Guest_` /
/// `Bot_` prefixes are reserved. The server stays authoritative.
abstract final class NicknameRules {
  static const int minLength = 3;
  static const int maxLength = 16;

  static final RegExp _pattern = RegExp(r'^[A-Za-z0-9_]{3,16}$');
  static final RegExp _reserved = RegExp('^(guest|bot)_', caseSensitive: false);

  static String normalize(String raw) => raw.trim();

  static bool isValid(String raw) {
    final value = normalize(raw);
    return _pattern.hasMatch(value) && !_reserved.hasMatch(value);
  }
}
