import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/usecases/ensure_fresh_guest_session_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_guest_use_case.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_event.dart';
import 'package:street_bridge/features/auth/presentation/bloc/auth_state.dart';

class _MockEnsureFreshGuestSessionUseCase extends Mock
    implements EnsureFreshGuestSessionUseCase;

class _MockSignOutGuestUseCase extends Mock implements SignOutGuestUseCase;

void main() {
  late _MockEnsureFreshGuestSessionUseCase ensureFreshGuestSession;
  late _MockSignOutGuestUseCase signOutGuest;

  final profile = GuestProfile(
    userId: 'uid-7777',
    guestCode: '7777',
    displayName: 'Guest_7777',
    createdAt: DateTime.utc(2026, 12, 8, 18),
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    ensureFreshGuestSession = _MockEnsureFreshGuestSessionUseCase();
    signOutGuest = _MockSignOutGuestUseCase();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'should emit loading then authenticated when BootstrapSessionRequested succeeds',
      build: () {
        when(() => ensureFreshGuestSession(any()))
            .thenAnswer((_) async => Right(profile));
        return AuthBloc(ensureFreshGuestSession, signOutGuest);
      },
      act: (bloc) => bloc.add(const BootstrapSessionRequested()),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should clear stale failure before loading and emit authenticated on retry',
      build: () {
        var calls = 0;
        when(() => ensureFreshGuestSession(any())).thenAnswer((_) async {
          calls += 1;
          if (calls == 1) {
            return const Left(NetworkFailure('No internet'));
          }
          return Right(profile);
        });
        return AuthBloc(ensureFreshGuestSession, signOutGuest);
      },
      act: (bloc) async {
        bloc.add(const BootstrapSessionRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const BootstrapSessionRequested());
      },
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        const AuthState(
          status: AuthStatus.failure,
          failure: NetworkFailure('No internet'),
        ),
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should drop duplicate BootstrapSessionRequested while in flight (droppable)',
      build: () {
        final completer = Completer<Either<Failure, GuestProfile>>();
        when(() => ensureFreshGuestSession(any())).thenAnswer((_) {
          Future<void>.delayed(
            const Duration(milliseconds: 20),
            () => completer.complete(Right(profile)),
          );
          return completer.future;
        });
        return AuthBloc(ensureFreshGuestSession, signOutGuest);
      },
      act: (bloc) {
        bloc
          ..add(const BootstrapSessionRequested())
          ..add(const BootstrapSessionRequested());
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const AuthState(status: AuthStatus.loading),
        AuthState(status: AuthStatus.authenticated, profile: profile),
      ],
      verify: (_) {
        verify(() => ensureFreshGuestSession(any())).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'should reset state to initial when ExitAppRequested succeeds',
      build: () {
        when(() => signOutGuest(any()))
            .thenAnswer((_) async => const Right(unit));
        return AuthBloc(ensureFreshGuestSession, signOutGuest);
      },
      seed: () => AuthState(status: AuthStatus.authenticated, profile: profile),
      act: (bloc) => bloc.add(const ExitAppRequested()),
      expect: () => [
        AuthState(status: AuthStatus.loading, profile: profile),
        const AuthState(),
      ],
    );
  });
}
