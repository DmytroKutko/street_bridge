import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/error/failure_message_key.dart';

/// Keys whose Ukrainian text is legitimately identical to English.
const _sameInEveryLocale = {'common.app_name', 'game.score_pill'};

/// Static `'a.b.c'.tr(` / `.plural(` / `.tr(...)` keys referenced in `lib/`.
Set<String> _keysUsedInLib() {
  final keyCall = RegExp(
    r"'([a-z0-9_]+(?:\.[a-z0-9_]+)+)'\s*\.(?:tr|plural)\(",
  );
  return {
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        for (final match in keyCall.allMatches(file.readAsStringSync()))
          match[1]!,
  };
}

const _pluralForms = {'zero', 'one', 'two', 'few', 'many', 'other'};

/// Plural categories every plural key must define, per locale (CLDR).
const _requiredPluralForms = {
  'en': {'one', 'other'},
  'uk': {'one', 'few', 'many', 'other'},
};

Map<String, Object?> _load(String locale) =>
    jsonDecode(File('assets/translations/$locale.json').readAsStringSync())
        as Map<String, Object?>;

bool _isPluralGroup(Object? node) =>
    node is Map<String, Object?> &&
    node.isNotEmpty &&
    node.keys.every(_pluralForms.contains);

/// Flattens to `key → value`, keeping plural groups as single entries.
Map<String, Object?> _flatten(Map<String, Object?> node, [String prefix = '']) {
  final result = <String, Object?>{};
  node.forEach((key, value) {
    final path = '$prefix$key';
    if (value is Map<String, Object?> && !_isPluralGroup(value)) {
      result.addAll(_flatten(value, '$path.'));
    } else {
      result[path] = value;
    }
  });
  return result;
}

Set<String> _placeholders(Object? value) {
  final texts = value is Map<String, Object?>
      ? value.values.whereType<String>()
      : [?value as String?];
  return {
    for (final text in texts)
      for (final match in RegExp(r'\{(\w+)\}').allMatches(text)) match[1]!,
  };
}

void main() {
  final flat = {
    for (final locale in _requiredPluralForms.keys)
      locale: _flatten(_load(locale)),
  };

  group('translations', () {
    test('should define identical key sets in en.json and uk.json', () {
      final en = flat['en']!.keys.toSet();
      final uk = flat['uk']!.keys.toSet();
      expect(uk.difference(en), isEmpty, reason: 'keys missing in en.json');
      expect(en.difference(uk), isEmpty, reason: 'keys missing in uk.json');
    });

    test('should keep plural groups plural in every locale with all '
        'required forms', () {
      for (final MapEntry(key: locale, value: entries) in flat.entries) {
        for (final MapEntry(:key, :value) in entries.entries) {
          final enIsPlural = _isPluralGroup(flat['en']![key]);
          expect(
            _isPluralGroup(value),
            enIsPlural,
            reason: '$locale:$key plural shape differs from en',
          );
          if (value is Map<String, Object?>) {
            expect(
              value.keys.toSet().containsAll(_requiredPluralForms[locale]!),
              isTrue,
              reason: '$locale:$key needs ${_requiredPluralForms[locale]}',
            );
          }
        }
      }
    });

    test('should use the same placeholders and no empty values', () {
      for (final MapEntry(:key, value: enValue) in flat['en']!.entries) {
        final ukValue = flat['uk']![key];
        expect(
          _placeholders(ukValue),
          _placeholders(enValue),
          reason: 'placeholders differ for $key',
        );
        for (final value in [enValue, ukValue]) {
          final texts = value is Map<String, Object?> ? value.values : [value];
          for (final text in texts) {
            expect(
              text is String && text.trim().isNotEmpty,
              isTrue,
              reason: 'empty value for $key',
            );
          }
        }
      }
    });

    test('should define every static key the client translates', () {
      final used = _keysUsedInLib();
      expect(used, isNotEmpty);
      for (final key in used) {
        for (final locale in flat.keys) {
          expect(
            flat[locale]!.containsKey(key),
            isTrue,
            reason: '$locale:$key',
          );
        }
      }
    });

    test('should not leave English copies in uk.json', () {
      for (final MapEntry(:key, value: enValue) in flat['en']!.entries) {
        if (_sameInEveryLocale.contains(key)) continue;
        expect(
          flat['uk']![key],
          isNot(enValue),
          reason: 'uk:$key is still the English text',
        );
      }
    });

    test('should translate every error code the client maps', () {
      final codes = {
        ...FailureMessageKeys.backendCodes,
        ...FailureMessageKeys.ruleCodes.map((code) => 'RULE_$code'),
        ...FailureMessageKeys.aliases.keys,
      };
      for (final code in codes) {
        final key = failureCodeMessageKey(code);
        expect(key, isNot(FailureMessageKeys.generic), reason: code);
        for (final locale in flat.keys) {
          expect(
            flat[locale]!.containsKey(key),
            isTrue,
            reason: '$locale:$key',
          );
        }
      }
    });
  });
}
