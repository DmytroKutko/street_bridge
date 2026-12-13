import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/add_bot_button.dart';
import 'package:street_bridge/features/lobby/presentation/widgets/player_picker_row.dart';

/// Live guest picker with immediate digit filtering (from the 1st digit)
/// and Realtime availability badges (Online / In Table / Offline).
class PlayerPickerDropdown extends StatefulWidget {
  const PlayerPickerDropdown({
    required this.searchResults,
    required this.isSearching,
    required this.isSubmitting,
    required this.occupiedUserIds,
    required this.onDigitsChanged,
    required this.onSelectPlayer,
    required this.canAddBot,
    required this.onAddBot,
    super.key,
  });

  final List<PlayerSearchResult> searchResults;
  final bool isSearching;
  final bool isSubmitting;
  final Set<String> occupiedUserIds;
  final ValueChanged<String> onDigitsChanged;
  final ValueChanged<String> onSelectPlayer;

  /// True while an opponent slot is open and no lobby action is in flight.
  final bool canAddBot;
  final VoidCallback onAddBot;

  @override
  State<PlayerPickerDropdown> createState() => _PlayerPickerDropdownState();
}

class _PlayerPickerDropdownState extends State<PlayerPickerDropdown> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: AppColors.accentNeonCyan,
      glowColor: AppColors.accentNeonCyan.withValues(alpha: 0.25),
      glowBlurSigma: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'lobby.add_player'.tr().toUpperCase(),
            style: AppTypography.gameButton(
              fontSize: 16,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'lobby.search_placeholder'.tr(),
            style: AppTypography.body(fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.sm),
          AddBotButton(isEnabled: widget.canAddBot, onPressed: widget.onAddBot),
          const SizedBox(height: AppSpacing.sm),
          _PickerSearchInput(
            controller: _controller,
            onDigitsChanged: widget.onDigitsChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: _PickerResultsBody(
              searchResults: widget.searchResults,
              isSearching: widget.isSearching,
              isSubmitting: widget.isSubmitting,
              occupiedUserIds: widget.occupiedUserIds,
              onSelectPlayer: widget.onSelectPlayer,
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerSearchInput extends StatelessWidget {
  const _PickerSearchInput({
    required this.controller,
    required this.onDigitsChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onDigitsChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'lobby_search_digits_input',
      // Container only: the inner TextField provides the editable node, so a
      // second `textField` node here would surface as a disabled duplicate.
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.bgRoomDeep,
          border: Border.all(color: AppColors.accentNeonCyan, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              Text(
                'Guest_',
                style: AppTypography.mono(
                  fontSize: 15,
                  color: AppColors.textMuted,
                ),
              ),
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('lobby_search_digits_input'),
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: AppTypography.mono(fontSize: 15),
                  cursorColor: AppColors.accentNeonCyan,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: onDigitsChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerResultsBody extends StatelessWidget {
  const _PickerResultsBody({
    required this.searchResults,
    required this.isSearching,
    required this.isSubmitting,
    required this.occupiedUserIds,
    required this.onSelectPlayer,
  });

  final List<PlayerSearchResult> searchResults;
  final bool isSearching;
  final bool isSubmitting;
  final Set<String> occupiedUserIds;
  final ValueChanged<String> onSelectPlayer;

  @override
  Widget build(BuildContext context) {
    if (isSearching && searchResults.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.accentNeonCyan,
            ),
          ),
        ),
      );
    }
    if (searchResults.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Text(
          'lobby.search_empty'.tr(),
          textAlign: TextAlign.center,
          style: AppTypography.body(fontSize: 13, color: AppColors.textMuted),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: searchResults.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) {
        final player = searchResults[index];
        final canInvite =
            player.availability == PlayerAvailability.online &&
            !occupiedUserIds.contains(player.userId) &&
            !isSubmitting;
        return PlayerPickerRow(
          player: player,
          canInvite: canInvite,
          onTap: () => onSelectPlayer(player.userId),
        );
      },
    );
  }
}
