import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Loads the real `assets/translations/<languageCode>.json` from disk so
/// widget tests render production copy in any supported locale.
final class FileTranslationsLoader extends AssetLoader {
  const FileTranslationsLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      jsonDecode(
        File('assets/translations/${locale.languageCode}.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
}

/// Wraps [child] in [EasyLocalization] + [MaterialApp] using real
/// translations, starting in [locale].
Widget localizedTestApp({
  required Widget child,
  Locale locale = const Locale('en'),
}) {
  return EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('uk')],
    path: 'assets/translations',
    fallbackLocale: const Locale('en'),
    startLocale: locale,
    saveLocale: false,
    ignorePluralRules: false,
    assetLoader: const FileTranslationsLoader(),
    child: Builder(
      builder: (context) => MaterialApp(
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        home: child,
      ),
    ),
  );
}
