import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/menu/presentation/widgets/invite_inviter_card.dart';

/// Real-time incoming table invitation modal with live expiry countdown and
/// Accept / Decline actions.
class IncomingInviteModal extends StatefulWidget {
  const IncomingInviteModal({
    required this.invite,
    required this.isSubmitting,
    required this.onAccept,
    required this.onDecline,
    required this.onExpired,
    super.key,
  });

  final TableInvite invite;
  final bool isSubmitting;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onExpired;

  @override
  State<IncomingInviteModal> createState() => _IncomingInviteModalState();
}

class _IncomingInviteModalState extends State<IncomingInviteModal> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _notifiedExpired = false;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(_syncRemaining);
    });
  }

  @override
  void didUpdateWidget(covariant IncomingInviteModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.invite.inviteId != widget.invite.inviteId ||
        oldWidget.invite.expiresAt != widget.invite.expiresAt) {
      _notifiedExpired = false;
      _syncRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncRemaining() {
    final diff = widget.invite.expiresAt.difference(DateTime.now().toUtc());
    if (diff <= Duration.zero) {
      _remaining = Duration.zero;
      if (!_notifiedExpired) {
        _notifiedExpired = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onExpired();
        });
      }
      return;
    }
    _remaining = diff;
  }

  String _formatRemaining(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 3599);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final formatted = _formatRemaining(_remaining);
    final hostName = widget.invite.inviterDisplayName;

    return PixelModalBackdrop(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'invite.title'.tr().toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTypography.modalTitle(),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InviteInviterCard(hostName: hostName),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'invite.expires_in'.tr(namedArgs: {'time': formatted}),
            textAlign: TextAlign.center,
            style: AppTypography.mono(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  semanticsId: 'invite_decline_button',
                  label: 'invite.decline'.tr(),
                  expand: true,
                  height: 48,
                  fontSize: 17,
                  onPressed: widget.isSubmitting ? null : widget.onDecline,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PixelButton(
                  semanticsId: 'invite_accept_button',
                  label: 'invite.accept'.tr(),
                  variant: PixelButtonVariant.primary,
                  expand: true,
                  height: 48,
                  fontSize: 17,
                  isLoading: widget.isSubmitting,
                  onPressed: widget.isSubmitting ? null : widget.onAccept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
