import '../../../core/error/result.dart';
import '../../profile/domain/entities/user_profile.dart';
import '../../profile/domain/repositories/profile_repository.dart';
import 'auth_repository.dart';

/// Creates an auth account and saves the initial profile to Firestore.
///
/// This orchestrates [AuthRepository] and [ProfileRepository] — if sign-up
/// succeeds but profile creation fails, the auth account still exists so the
/// user can retry on next login.
class SignUpUseCase {
  const SignUpUseCase(this._auth, this._profile);

  final AuthRepository _auth;
  final ProfileRepository _profile;

  Future<Result<UserProfile>> call({
    required String name,
    required String email,
    required String password,
    int? age,
    double? weightKg,
    double? heightCm,
  }) async {
    final signUpResult = await _auth.signUp(email: email, password: password);
    switch (signUpResult) {
      case Fail(:final failure):
        return Fail(failure);
      case Success(:final data):
        final uid = data;
        final profile = UserProfile(
          uid: uid,
          name: name,
          email: email,
          age: age,
          weightKg: weightKg,
          heightCm: heightCm,
        );
        final saveResult = await _profile.saveProfile(profile);
        switch (saveResult) {
          case Fail(:final failure):
            return Fail(failure);
          case Success():
            return Success(profile);
        }
    }
  }
}
