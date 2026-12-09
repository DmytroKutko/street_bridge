import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';

/// Parameters for accepting or declining a pending table invitation.
final class RespondInviteParams extends Equatable {
  const RespondInviteParams({required this.inviteId, required this.action});

  final String inviteId;
  final InviteResponseAction action;

  @override
  List<Object?> get props => [inviteId, action];
}

/// Accepts or declines an incoming table invitation as the invited player.
abstract interface class RespondInviteUseCase
    implements UseCase<RespondInviteResult, RespondInviteParams>;

@LazySingleton(as: RespondInviteUseCase)
final class RespondInviteUseCaseImpl implements RespondInviteUseCase {
  const RespondInviteUseCaseImpl(this._repository);

  final LobbyRepository _repository;

  @override
  Future<Either<Failure, RespondInviteResult>> call(
    RespondInviteParams params,
  ) {
    return _repository.respondInvite(
      inviteId: params.inviteId,
      action: params.action,
    );
  }
}
