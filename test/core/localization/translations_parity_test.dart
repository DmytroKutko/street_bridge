import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/error/failure_message_key.dart';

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
