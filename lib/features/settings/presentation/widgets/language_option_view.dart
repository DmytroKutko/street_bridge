import 'package:flutter/material.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Display helpers for a concrete [AppLanguage] in the Options picker.
extension AppLanguageView on AppLanguage {
  /// Language name in its own language (an English speaker must find
  /// "English" in a Ukrainian UI), so it is never translated.
  String get nativeName => switch (this) {
    AppLanguage.uk => 'Українська',
    AppLanguage.en || AppLanguage.system => 'English',
  };

  SvgGenImage get flag => switch (this) {
    AppLanguage.uk => Assets.flags.flagUk,
    AppLanguage.en || AppLanguage.system => Assets.flags.flagEn,
  };

  /// `Semantics` identifier of this language's picker option.
  String get optionSemanticsId => 'options_language_option_$name';
}

/// Small framed country flag.
class LanguageFlag extends StatelessWidget {
  const LanguageFlag({required this.language, super.key});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(border: Border.all(color: AppColors.borderHud)),
      // Flags differ in aspect ratio (UK 2:1, UA 3:2): crop both to 3:2.
      child: ClipRect(
        child: SizedBox(
          width: 27,
          height: 18,
          child: language.flag.svg(fit: BoxFit.cover),
        ),
      ),
    );
  }
}

/// One picker entry: flag, native name and a check mark when [selected].
class LanguageOptionTile extends StatelessWidget {
  const LanguageOptionTile({
    required this.language,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final id = language.optionSemanticsId;
    return Semantics(
      identifier: id,
      button: true,
      selected: selected,
      label: language.nativeName,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey<String>(id),
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          color: selected ? AppColors.surfaceButtonHover : null,
          child: Row(
            children: [
              LanguageFlag(language: language),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  language.nativeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.gameHud(
                    fontSize: 17,
                    color: selected
                        ? AppColors.accentNeonCyan
                        : AppColors.textLight,
                  ),
                ),
              ),
              if (selected)
                const Icon(Icons.check, color: AppColors.accentNeonCyan),
            ],
          ),
        ),
      ),
    );
  }
}
