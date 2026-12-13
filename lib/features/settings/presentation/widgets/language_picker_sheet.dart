import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/settings/presentation/widgets/language_option_view.dart';

/// Phone / tablet language picker: a bottom sheet with a scrollable list of
/// [AppLanguage.pickable] options. Resolves to the tapped language, or `null`
/// when dismissed.
Future<AppLanguage?> showLanguagePickerSheet(
  BuildContext context, {
  required AppLanguage selected,
}) {
  return showModalBottomSheet<AppLanguage>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: AppColors.bgPanelDark,
    shape: const Border(
      top: BorderSide(color: AppColors.accentNeonCyan, width: 2),
    ),
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => _LanguagePickerSheet(selected: selected),
  );
}

class _LanguagePickerSheet extends StatelessWidget {
  const _LanguagePickerSheet({required this.selected});

  final AppLanguage selected;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    return Semantics(
      identifier: 'options_language_sheet',
      container: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Text(
                'options.language'.tr(),
                style: AppTypography.modalTitle(),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                // Keep the last option clear of the gesture / home bar.
                padding: EdgeInsets.only(
                  bottom:
                      AppSpacing.md + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  for (final language in AppLanguage.pickable)
                    LanguageOptionTile(
                      language: language,
                      selected: language == selected,
                      onTap: () => Navigator.of(context).pop(language),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
