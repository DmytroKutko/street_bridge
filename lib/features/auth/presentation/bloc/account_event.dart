import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';
import 'package:street_bridge/features/auth/presentation/bloc/account_state.dart';

/// Events processed by `AccountBloc`.
sealed class AccountEvent extends Equatable {
  const AccountEvent();

  @override
  List<Object?> get props => const [];
}

/// Remembers the guest identity and loads its completed match count.
final class AccountStarted extends AccountEvent {
  const AccountStarted();
}

final class AccountModeChanged extends AccountEvent {
  const AccountModeChanged(this.mode);

  final AccountMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Debounced live nickname availability check (Register tab).
final class AccountNicknameChanged extends AccountEvent {
  const AccountNicknameChanged(this.nickname);

  final String nickname;

  @override
  List<Object?> get props => [nickname];
}

/// Sign in (Sign in tab) or create an account (Register tab).
final class AccountEmailSubmitted extends AccountEvent {
  const AccountEmailSubmitted({
    required this.email,
    required this.password,
    this.nickname = '',
  });

  final String email;
  final String password;
  final String nickname;

  // The password is excluded so it never reaches BLoC logs.
  @override
  List<Object?> get props => [email, nickname];

  @override
  String toString() => 'AccountEmailSubmitted(email: $email)';
}

final class AccountSocialRequested extends AccountEvent {
  const AccountSocialRequested(this.provider);

  final SocialProvider provider;

  @override
  List<Object?> get props => [provider];
}

/// Answer to "You played N matches as a guest. Add them to your account?".
final class AccountImportDecided extends AccountEvent {
  const AccountImportDecided({required this.accept});

  final bool accept;

  @override
  List<Object?> get props => [accept];
}

final class AccountPasswordResetRequested extends AccountEvent {
  const AccountPasswordResetRequested(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}
