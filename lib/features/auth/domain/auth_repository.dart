import '../../../core/error/result.dart';

/// Contract for authentication operations.
///
/// Implementations live in the data layer and wrap Firebase Auth (or any other
/// provider). The domain and presentation layers depend only on this interface.
abstract class AuthRepository {
  /// Stream of the signed-in user's UID, or `null` when signed out.
  Stream<String?> get authStateChanges;

  /// UID of the currently signed-in user, or `null`.
  String? get currentUserId;

  /// Creates a new account. Returns the new user's UID on success.
  Future<Result<String>> signUp({
    required String email,
    required String password,
  });

  /// Signs in with email and password.
  Future<Result<void>> signIn({
    required String email,
    required String password,
  });

  /// Sends a password-reset email.
  Future<Result<void>> sendPasswordReset(String email);

  /// Signs the current user out.
  Future<Result<void>> signOut();

  /// Permanently deletes the current auth account.
  /// Call after deleting user data from Firestore.
  Future<Result<void>> deleteAuthAccount();
}
