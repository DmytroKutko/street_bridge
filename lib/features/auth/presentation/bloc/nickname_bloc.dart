import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/analytics/auth_analytics.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/usecases/check_nickname_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/complete_registration_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_account_info_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/nickname_state.dart';

/// Completes a registered account that has no nickname yet (first Google /
/// Apple sign-in, or an interrupted email registration).
@injectable
final class NicknameBloc extends Bloc<NicknameEvent, NicknameState> {
  NicknameBloc(
    this._checkNickname,
    this._completeRegistration,
    this._signOut,
    this._getAccountInfo,
    this._analytics, {
    @factoryParam Duration? debounce,
  }) : _debounce = debounce ?? const Duration(milliseconds: 450),
       super(const NicknameState()) {
    on<NicknameInputChanged>(_onInputChanged, transformer: restartable());
    on<NicknameSubmitted>(_onSubmitted, transformer: droppable());
    on<NicknameSignOutRequested>(_onSignOut, transformer: droppable());
  }

  final CheckNicknameAvailabilityUseCase _checkNickname;
  final CompleteRegistrationUseCase _completeRegistration;
  final SignOutUseCase _signOut;
  final GetAccountInfoUseCase _getAccountInfo;
  final AuthAnalytics _analytics;
  final Duration _debounce;

  Future<void> _onInputChanged(
    NicknameInputChanged event,
    Emitter<NicknameState> emit,
  ) async {
    if (event.nickname.trim().isEmpty) {
      emit(state.copyWith(nicknameCheck: NicknameCheckStatus.idle));
      return;
    }
    emit(state.copyWith(nicknameCheck: NicknameCheckStatus.checking));
    await Future<void>.delayed(_debounce);
    final result = await _checkNickname(
      CheckNicknameParams(nickname: event.nickname),
    );
    emit(
      state.copyWith(
        nicknameCheck: result.fold(
          (_) => NicknameCheckStatus.unknown,
          (availability) => switch (availability) {
            NicknameAvailability.available => NicknameCheckStatus.available,
            NicknameAvailability.taken => NicknameCheckStatus.taken,
            NicknameAvailability.invalid => NicknameCheckStatus.invalid,
          },
        ),
      ),
    );
  }

  Future<void> _onSubmitted(
    NicknameSubmitted event,
    Emitter<NicknameState> emit,
  ) async {
    emit(state.copyWith(status: NicknameStatus.submitting, failure: null));
    final result = await _completeRegistration(
      CompleteRegistrationParams(nickname: event.nickname),
    );
    if (result.isRight()) {
      final account = _getAccountInfo(const NoParams()).getOrElse((_) => null);
      _analytics.signedUp(account?.method ?? AccountSignInMethod.other);
    }
    emit(
      result.fold(
        (failure) =>
            state.copyWith(status: NicknameStatus.idle, failure: failure),
        (_) => state.copyWith(status: NicknameStatus.completed),
      ),
    );
  }

  Future<void> _onSignOut(
    NicknameSignOutRequested event,
    Emitter<NicknameState> emit,
  ) async {
    emit(state.copyWith(status: NicknameStatus.submitting, failure: null));
    final result = await _signOut(const NoParams());
    emit(
      result.fold(
        (failure) =>
            state.copyWith(status: NicknameStatus.idle, failure: failure),
        (_) => state.copyWith(status: NicknameStatus.signedOut),
      ),
    );
  }
}
