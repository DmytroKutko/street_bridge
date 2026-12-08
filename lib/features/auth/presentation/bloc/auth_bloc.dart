import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/ensure_fresh_guest_session_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_guest_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_state.dart';

/// Orchestrates cold-start anonymous guest bootstrap and exit sign-out.
@injectable
final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._ensureFreshGuestSession, this._signOutGuest)
    : super(const AuthState()) {
    on<BootstrapSessionRequested>(
      _onBootstrapSessionRequested,
      transformer: droppable(),
    );
    on<ExitAppRequested>(_onExitAppRequested, transformer: droppable());
  }

  final EnsureFreshGuestSessionUseCase _ensureFreshGuestSession;
  final SignOutGuestUseCase _signOutGuest;

  Future<void> _onBootstrapSessionRequested(
    BootstrapSessionRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, failure: null));

    final result = await _ensureFreshGuestSession(const NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: AuthStatus.failure, failure: failure)),
      (profile) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          profile: profile,
          failure: null,
        ),
      ),
    );
  }

  Future<void> _onExitAppRequested(
    ExitAppRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, failure: null));

    final result = await _signOutGuest(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.failure,
          profile: null,
          failure: failure,
        ),
      ),
      (_) => emit(const AuthState()),
    );
  }
}
