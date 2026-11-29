import '../../../../core/error/result.dart';
import '../../../auth/domain/auth_repository.dart';
import '../repositories/profile_repository.dart';

/// Deletes all user data from Firestore, then deletes the auth account.
///
/// Order matters: data must be deleted first because Firestore security rules
/// require authentication. If the data delete fails, the auth account is left
/// intact so the user can retry.
class DeleteAccountUseCase {
  const DeleteAccountUseCase(this._auth, this._profile);

  final AuthRepository _auth;
  final ProfileRepository _profile;

  Future<Result<void>> call(String uid) async {
    final dataResult = await _profile.deleteAllData(uid);
    switch (dataResult) {
      case Fail():
        return dataResult;
      case Success():
        return _auth.deleteAuthAccount();
    }
  }
}
