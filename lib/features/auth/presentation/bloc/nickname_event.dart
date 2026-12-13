import 'package:equatable/equatable.dart';

/// Events processed by `NicknameBloc`.
sealed class NicknameEvent extends Equatable {
  const NicknameEvent();

  @override
  List<Object?> get props => const [];
}

final class NicknameInputChanged extends NicknameEvent {
  const NicknameInputChanged(this.nickname);

  final String nickname;

  @override
  List<Object?> get props => [nickname];
}

final class NicknameSubmitted extends NicknameEvent {
  const NicknameSubmitted(this.nickname);

  final String nickname;

  @override
  List<Object?> get props => [nickname];
}

/// Abandons the registered account and returns to a new guest.
final class NicknameSignOutRequested extends NicknameEvent {
  const NicknameSignOutRequested();
}
