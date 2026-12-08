import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/menu/domain/repositories/menu_repository.dart';

/// Reads the semantic app version string displayed in the Main Menu footer.
abstract interface class GetAppVersionUseCase
    implements UseCase<String, NoParams>;

@LazySingleton(as: GetAppVersionUseCase)
final class GetAppVersionUseCaseImpl implements GetAppVersionUseCase {
  const GetAppVersionUseCaseImpl(this._repository);

  final MenuRepository _repository;

  @override
  Future<Either<Failure, String>> call(NoParams params) async {
    return Right<Failure, String>(await _repository.getAppVersion());
  }
}
