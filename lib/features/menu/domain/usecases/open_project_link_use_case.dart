import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart';

/// Parameters for opening a public project page.
final class OpenProjectLinkParams extends Equatable {
  const OpenProjectLinkParams({required this.link});

  final ProjectLink link;

  @override
  List<Object?> get props => [link];
}

/// Opens a [ProjectLink] in a new browser tab.
abstract interface class OpenProjectLinkUseCase
    implements UseCase<Unit, OpenProjectLinkParams>;

@LazySingleton(as: OpenProjectLinkUseCase)
final class OpenProjectLinkUseCaseImpl implements OpenProjectLinkUseCase {
  const OpenProjectLinkUseCaseImpl(this._repository);

  final MenuRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(OpenProjectLinkParams params) {
    return _repository.openProjectLink(params.link);
  }
}
