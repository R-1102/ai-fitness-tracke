import '../../../../core/error/result.dart';
import '../entities/user_profile.dart';

/// Contract for user profile persistence.
abstract class ProfileRepository {
  /// Real-time stream of the user's profile. Emits `null` if the profile
  /// document does not exist yet (e.g. right after sign-up).
  Stream<UserProfile?> watchProfile(String uid);

  /// Creates or updates the user's profile (merge write).
  Future<Result<void>> saveProfile(UserProfile profile);

  /// Deletes all stored data for [uid] (profile + sessions).
  /// Called before deleting the auth account.
  Future<Result<void>> deleteAllData(String uid);
}
