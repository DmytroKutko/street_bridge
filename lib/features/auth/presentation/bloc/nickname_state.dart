import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';

part 'nickname_state.freezed.dart';

enum NicknameStatus { idle, submitting, completed, signedOut }

/// Single immutable state emitted by `NicknameBloc`.
@freezed
abstract class NicknameState with _$NicknameState {
  const factory NicknameState({
    @Default(NicknameStatus.idle) NicknameStatus status,
    @Default(NicknameCheckStatus.idle) NicknameCheckStatus nicknameCheck,
    Failure? failure,
  }) = _NicknameState;
}
