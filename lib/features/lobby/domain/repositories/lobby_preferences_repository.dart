import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';

/// Device-local lobby flags (one-time notices) kept out of the BLoC.
abstract interface class LobbyPreferencesRepository {
  /// Whether the one-time "Playing with bots" notice was already shown.
  bool get wasBotsNoticeShown;

  /// Persists that the bots notice was shown so it never appears again.
  Future<Either<Failure, Unit>> markBotsNoticeShown();
}
