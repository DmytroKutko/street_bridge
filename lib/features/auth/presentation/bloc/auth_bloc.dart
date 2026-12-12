import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/ensure_guest_session_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_state.dart';

/// Orchestrates the cold-start restore of the persistent anonymous guest.
@injectable
final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._ensureGuestSession, this._getCachedGuestProfile)
    : super(const AuthState()) {
    on<BootstrapSessionRequested>(
      _onBootstrapSessionRequested,
      transformer: droppable(),
    );
  }

  final EnsureGuestSessionUseCase _ensureGuestSession;
  final GetCachedGuestProfileUseCase _getCachedGuestProfile;

  Future<void> _onBootstrapSessionRequested(
    BootstrapSessionRequested event,
    Emitter<AuthState> emit,
  ) async {
    final cached = _getCachedGuestProfile(const NoParams())
        .getOrElse((_) => null);
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        profile: state.profile ?? cached,
        failure: null,
      ),
    );

    final result = await _ensureGuestSession(const NoParams());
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
}
