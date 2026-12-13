import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';

/// Helper line under a nickname field for the live availability check.
({String text, Color color}) nicknameCheckHelper(NicknameCheckStatus status) {
  return switch (status) {
    NicknameCheckStatus.idle => (
      text: 'account.nickname_hint'.tr(),
      color: AppColors.textSecondary,
    ),
    NicknameCheckStatus.checking => (
      text: 'account.nickname_status.checking'.tr(),
      color: AppColors.textSecondary,
    ),
    NicknameCheckStatus.available => (
      text: 'account.nickname_status.available'.tr(),
      color: AppColors.statusOnline,
    ),
    NicknameCheckStatus.taken => (
      text: 'account.nickname_status.taken'.tr(),
      color: AppColors.statusError,
    ),
    NicknameCheckStatus.invalid => (
      text: 'account.nickname_status.invalid'.tr(),
      color: AppColors.statusError,
    ),
    NicknameCheckStatus.unknown => (
      text: 'account.nickname_status.unknown'.tr(),
      color: AppColors.statusWarning,
    ),
  };
}
