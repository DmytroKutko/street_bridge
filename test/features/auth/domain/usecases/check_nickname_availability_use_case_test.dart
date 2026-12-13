import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/repositories/account_repository.dart';
import 'package:street_bridge/features/auth/domain/usecases/check_nickname_availability_use_case.dart';

class _MockAccountRepository extends Mock implements AccountRepository;

void main() {
  late _MockAccountRepository repository;
  late CheckNicknameAvailabilityUseCaseImpl useCase;

  setUp(() {
    repository = _MockAccountRepository();
    useCase = CheckNicknameAvailabilityUseCaseImpl(repository);
    when(() => repository.checkNickname(any()))
        .thenAnswer((_) async => const Right(NicknameAvailability.available));
  });

  test('should ask the server with the trimmed nickname', () async {
    final result = await useCase(
      const CheckNicknameParams(nickname: '  NeonAce '),
    );

    expect(
      result,
      const Right<Failure, NicknameAvailability>(
        NicknameAvailability.available,
      ),
    );
    verify(() => repository.checkNickname('NeonAce')).called(1);
  });

  test('should reject invalid nicknames locally', () async {
    for (final nickname in ['ab', 'Guest_1234', 'bot_x', 'no spaces!']) {
      final result = await useCase(CheckNicknameParams(nickname: nickname));

      expect(
        result,
        const Right<Failure, NicknameAvailability>(
          NicknameAvailability.invalid,
        ),
      );
    }
    verifyNever(() => repository.checkNickname(any()));
  });

  test('should pass server failures through', () async {
    when(() => repository.checkNickname(any()))
        .thenAnswer((_) async => const Left(NetworkFailure()));

    final result = await useCase(const CheckNicknameParams(nickname: 'Ace'));

    expect(result, const Left<Failure, NicknameAvailability>(NetworkFailure()));
  });
}
