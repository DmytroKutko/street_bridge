import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_info.freezed.dart';

/// Sign-in method of the current Firebase user.
enum AccountSignInMethod { anonymous, password, google, apple, other }

/// Snapshot of the signed-in Firebase identity (never contains secrets).
@freezed
abstract class AccountInfo with _$AccountInfo {
  const factory AccountInfo({
    required String uid,
    required AccountSignInMethod method,
    String? email,
    @Default(false) bool emailVerified,
  }) = _AccountInfo;

  const AccountInfo._();

  bool get isAnonymous => method == AccountSignInMethod.anonymous;
}
