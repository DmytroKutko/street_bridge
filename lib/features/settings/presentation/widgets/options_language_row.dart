import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_event.dart';
import 'package:street_bridge/features/settings/presentation/widgets/language_option_view.dart';
import 'package:street_bridge/features/settings/presentation/widgets/language_picker_sheet.dart';

/// Phones and tablets (Android / iOS) pick from a bottom sheet; Web and
/// desktop use an anchored dropdown.
bool get _useBottomSheetByPlatform =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Options row showing the active UI language (flag + native name) that
/// opens the language picker.
class OptionsLanguageRow extends StatelessWidget {
  const OptionsLanguageRow({this.useBottomSheet, super.key});

  /// Forces the picker style (tests); defaults to the platform convention.
  final bool? useBottomSheet;

  @override
  Widget build(BuildContext context) {
    // The active locale is the source of truth: with no explicit choice the
    // app follows the device, and the picker still shows a concrete language.
    final current = AppLanguage.fromLanguageCode(context.locale.languageCode);
    final asSheet = useBottomSheet ?? _useBottomSheetByPlatform;

    void choose(AppLanguage language) =>
        context.read<SettingsBloc>().add(AppLanguageChanged(language));

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.fromBorderSide(
          BorderSide(color: AppColors.borderHud, width: 1.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'options.language'.tr(),
                style: AppTypography.gameHud(
                  fontSize: 18,
                  color: AppColors.textLight,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (asSheet)
              _LanguageSelectorButton(
                current: current,
                onTap: () async {
                  final picked = await showLanguagePickerSheet(
                    context,
                    selected: current,
                  );
                  if (picked != null) choose(picked);
                },
              )
            else
              _LanguageDropdown(current: current, onSelected: choose),
          ],
        ),
      ),
    );
  }
}

/// Web / desktop dropdown anchored under the selector button.
class _LanguageDropdown extends StatefulWidget {
  const _LanguageDropdown({required this.current, required this.onSelected});

  final AppLanguage current;
  final ValueChanged<AppLanguage> onSelected;

  @override
  State<_LanguageDropdown> createState() => _LanguageDropdownState();
}

class _LanguageDropdownState extends State<_LanguageDropdown> {
  final MenuController _controller = MenuController();

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      controller: _controller,
      alignmentOffset: const Offset(0, 4),
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.bgPanelDark),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            side: BorderSide(color: AppColors.accentNeonCyan, width: 1.5),
          ),
        ),
      ),
      menuChildren: [
        for (final language in AppLanguage.pickable)
          SizedBox(
            width: 220,
            child: LanguageOptionTile(
              language: language,
              selected: language == widget.current,
              onTap: () {
                _controller.close();
                widget.onSelected(language);
              },
            ),
          ),
      ],
      builder: (context, controller, _) => _LanguageSelectorButton(
        current: widget.current,
        expanded: controller.isOpen,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Framed "flag + name + chevron" button opening the picker.
class _LanguageSelectorButton extends StatelessWidget {
  const _LanguageSelectorButton({
    required this.current,
    required this.onTap,
    this.expanded = false,
  });

  final AppLanguage current;
  final VoidCallback onTap;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    const id = 'options_language_selector';
    return Semantics(
      identifier: id,
      button: true,
      expanded: expanded,
      label: '${'options.language'.tr()}: ${current.nativeName}',
      onTap: onTap,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: const ValueKey<String>(id),
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.bgPanelDark,
              border: Border.all(color: AppColors.accentNeonCyan, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LanguageFlag(language: current),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  current.nativeName,
                  style: AppTypography.gameHud(
                    fontSize: 15,
                    color: AppColors.accentNeonCyan,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.accentNeonCyan,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
