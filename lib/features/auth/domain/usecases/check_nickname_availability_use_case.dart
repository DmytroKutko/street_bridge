import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_rules.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';

/// Validates a nickname locally, then asks the server whether it is free.
abstract interface class CheckNicknameAvailabilityUseCase
    implements UseCase<NicknameAvailability, CheckNicknameParams>;

@LazySingleton(as: CheckNicknameAvailabilityUseCase)
final class CheckNicknameAvailabilityUseCaseImpl
    implements CheckNicknameAvailabilityUseCase {
  const CheckNicknameAvailabilityUseCaseImpl(this._repository);

  final AccountRepository _repository;

  @override
  Future<Either<Failure, NicknameAvailability>> call(
    CheckNicknameParams params,
  ) {
    if (!NicknameRules.isValid(params.nickname)) {
      return Future.value(const Right(NicknameAvailability.invalid));
    }
    return _repository.checkNickname(NicknameRules.normalize(params.nickname));
  }
}

final class CheckNicknameParams extends Equatable {
  const CheckNicknameParams({required this.nickname});

  final String nickname;

  @override
  List<Object?> get props => [nickname];
}
