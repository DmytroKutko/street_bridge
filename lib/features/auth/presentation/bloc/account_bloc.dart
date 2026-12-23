import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/analytics/auth_analytics.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:street_bridge/features/auth/domain/usecases/check_nickname_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/discard_guest_import_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/import_guest_history_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/prepare_account_upgrade_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/register_with_email_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/send_password_reset_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_in_with_email_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_in_with_social_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';

/// Drives the Sign in / Register screen: email + password, Google, Apple,
/// password reset, live nickname checks, and the one-time guest history
/// import question.
@injectable
final class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc(
    this._prepareUpgrade,
    this._registerWithEmail,
    this._signInWithEmail,
    this._signInWithSocial,
    this._importGuestHistory,
    this._discardGuestImport,
    this._checkNickname,
    this._sendPasswordReset,
    this._analytics, {
    @factoryParam Duration? nicknameDebounce,
  }) : _nicknameDebounce =
           nicknameDebounce ?? const Duration(milliseconds: 450),
       super(const AccountState()) {
    on<AccountStarted>(_onStarted, transformer: droppable());
    on<AccountModeChanged>(_onModeChanged);
    on<AccountNicknameChanged>(_onNicknameChanged, transformer: restartable());
    on<AccountEmailSubmitted>(_onEmailSubmitted, transformer: droppable());
    on<AccountSocialRequested>(_onSocialRequested, transformer: droppable());
    on<AccountImportDecided>(_onImportDecided, transformer: droppable());
    on<AccountPasswordResetRequested>(
      _onPasswordResetRequested,
      transformer: droppable(),
    );
  }

  final PrepareAccountUpgradeUseCase _prepareUpgrade;
  final RegisterWithEmailUseCase _registerWithEmail;
  final SignInWithEmailUseCase _signInWithEmail;
  final SignInWithSocialUseCase _signInWithSocial;
  final ImportGuestHistoryUseCase _importGuestHistory;
  final DiscardGuestImportUseCase _discardGuestImport;
  final CheckNicknameAvailabilityUseCase _checkNickname;
  final SendPasswordResetUseCase _sendPasswordReset;
  final AuthAnalytics _analytics;
  final Duration _nicknameDebounce;

  // Held outside the state so credentials never reach BLoC logs or equality.
  RegisterWithEmailParams? _pendingRegistration;
  SocialProvider? _pendingProvider;
  AccountAuthOutcome? _pendingOutcome;

  Future<void> _onStarted(
    AccountStarted event,
    Emitter<AccountState> emit,
  ) async {
    emit(state.copyWith(status: AccountStatus.preparing, failure: null));
    final result = await _prepareUpgrade(const NoParams());
    // Without a count the flows still work; only the import question is
    // skipped, which keeps the guest UID by default (safest).
    emit(
      state.copyWith(
        status: AccountStatus.idle,
        guestMatchCount: result.getOrElse((_) => 0),
      ),
    );
  }

  void _onModeChanged(AccountModeChanged event, Emitter<AccountState> emit) {
    emit(state.copyWith(mode: event.mode, failure: null));
  }

  Future<void> _onNicknameChanged(
    AccountNicknameChanged event,
    Emitter<AccountState> emit,
  ) async {
    if (event.nickname.trim().isEmpty) {
      emit(state.copyWith(nicknameCheck: NicknameCheckStatus.idle));
      return;
    }
    emit(state.copyWith(nicknameCheck: NicknameCheckStatus.checking));
    // restartable() cancels this handler when the next keystroke arrives.
    await Future<void>.delayed(_nicknameDebounce);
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

  Future<void> _onEmailSubmitted(
    AccountEmailSubmitted event,
    Emitter<AccountState> emit,
  ) async {
    if (state.mode == AccountMode.signIn) {
      emit(state.copyWith(status: AccountStatus.submitting, failure: null));
      final result = await _signInWithEmail(
        SignInWithEmailParams(email: event.email, password: event.password),
      );
      _whenProfileReady(
        result,
        () => _analytics.loggedIn(AccountSignInMethod.password),
      );
      await _handleOutcome(result, emit);
      return;
    }

    final params = RegisterWithEmailParams(
      email: event.email,
      password: event.password,
      nickname: event.nickname,
      keepGuestHistory: true,
    );
    if (state.guestMatchCount > 0) {
      _pendingRegistration = params;
      emit(
        state.copyWith(
          status: AccountStatus.awaitingImportDecision,
          importContext: ImportPromptContext.register,
          failure: null,
        ),
      );
      return;
    }
    await _register(params, emit);
  }

  Future<void> _onSocialRequested(
    AccountSocialRequested event,
    Emitter<AccountState> emit,
  ) async {
    if (state.guestMatchCount > 0) {
      _pendingProvider = event.provider;
      emit(
        state.copyWith(
          status: AccountStatus.awaitingImportDecision,
          importContext: ImportPromptContext.social,
          failure: null,
        ),
      );
      return;
    }
    await _social(event.provider, keepGuestHistory: true, emit: emit);
  }

  Future<void> _onImportDecided(
    AccountImportDecided event,
    Emitter<AccountState> emit,
  ) async {
    if (state.status != AccountStatus.awaitingImportDecision) return;
    switch (state.importContext) {
      case ImportPromptContext.register:
        final pending = _pendingRegistration;
        _pendingRegistration = null;
        if (pending == null) return;
        await _register(
          RegisterWithEmailParams(
            email: pending.email,
            password: pending.password,
            nickname: pending.nickname,
            keepGuestHistory: event.accept,
          ),
          emit,
        );
      case ImportPromptContext.social:
        final provider = _pendingProvider;
        _pendingProvider = null;
        if (provider == null) return;
        await _social(provider, keepGuestHistory: event.accept, emit: emit);
      case ImportPromptContext.signIn:
        await _resolveSignInImport(accept: event.accept, emit: emit);
      case null:
        return;
    }
  }

  Future<void> _onPasswordResetRequested(
    AccountPasswordResetRequested event,
    Emitter<AccountState> emit,
  ) async {
    if (state.passwordResetSent || state.failure != null) {
      emit(state.copyWith(passwordResetSent: false, failure: null));
    }
    final result = await _sendPasswordReset(
      SendPasswordResetParams(email: event.email),
    );
    emit(
      result.fold(
        (failure) => state.copyWith(failure: failure),
        (_) => state.copyWith(passwordResetSent: true),
      ),
    );
  }

  Future<void> _register(
    RegisterWithEmailParams params,
    Emitter<AccountState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AccountStatus.submitting,
        importContext: null,
        failure: null,
      ),
    );
    final result = await _registerWithEmail(params);
    _whenProfileReady(
      result,
      () => _analytics.signedUp(AccountSignInMethod.password),
    );
    if (result.isRight()) {
      emit(state.copyWith(verificationEmailSent: true));
    }
    await _handleOutcome(result, emit);
  }

  Future<void> _social(
    SocialProvider provider, {
    required bool keepGuestHistory,
    required Emitter<AccountState> emit,
  }) async {
    emit(
      state.copyWith(
        status: AccountStatus.submitting,
        importContext: null,
        failure: null,
      ),
    );
    final result = await _signInWithSocial(
      SignInWithSocialParams(
        provider: provider,
        keepGuestHistory: keepGuestHistory,
      ),
    );
    _whenProfileReady(
      result,
      () => _analytics.loggedIn(switch (provider) {
        SocialProvider.google => AccountSignInMethod.google,
        SocialProvider.apple => AccountSignInMethod.apple,
      }),
    );
    await _handleOutcome(result, emit);
  }

  /// An account without a nickname is not registered yet: `NicknameBloc` logs
  /// its `sign_up` once the nickname is accepted.
  void _whenProfileReady(
    Either<Failure, AccountAuthOutcome> result,
    void Function() log,
  ) {
    if (result.fold((_) => false, (outcome) => !outcome.needsNickname)) log();
  }

  Future<void> _handleOutcome(
    Either<Failure, AccountAuthOutcome> result,
    Emitter<AccountState> emit,
  ) async {
    final failure = result.getLeft().toNullable();
    if (failure != null) {
      emit(state.copyWith(status: AccountStatus.idle, failure: failure));
      return;
    }
    final outcome = result.getRight().toNullable()!;
    if (outcome.canOfferGuestImport) {
      _pendingOutcome = outcome;
      emit(
        state.copyWith(
          status: AccountStatus.awaitingImportDecision,
          importContext: ImportPromptContext.signIn,
          guestMatchCount: outcome.guestMatchCount,
        ),
      );
      return;
    }
    _finish(outcome, emit);
  }

  Future<void> _resolveSignInImport({
    required bool accept,
    required Emitter<AccountState> emit,
  }) async {
    final outcome = _pendingOutcome;
    _pendingOutcome = null;
    if (outcome == null) return;
    if (!accept) {
      _discardGuestImport(const NoParams());
      _finish(outcome, emit);
      return;
    }
    emit(
      state.copyWith(
        status: AccountStatus.submitting,
        importContext: null,
        failure: null,
      ),
    );
    final result = await _importGuestHistory(const NoParams());
    // The account is already signed in: a failed import is reported on the
    // menu toast instead of blocking entry.
    emit(
      state.copyWith(
        importedMatches: result.getOrElse((_) => 0),
        failure: result.getLeft().toNullable(),
      ),
    );
    _finish(outcome, emit);
  }

  void _finish(AccountAuthOutcome outcome, Emitter<AccountState> emit) {
    emit(
      state.copyWith(
        status: outcome.needsNickname
            ? AccountStatus.needsNickname
            : AccountStatus.completed,
        importContext: null,
      ),
    );
  }
}
