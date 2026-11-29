import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/result.dart';
import '../domain/auth_repository.dart';

/// Firebase Authentication implementation of [AuthRepository].
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Stream<String?> get authStateChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  String? get currentUserId => _auth.currentUser?.uid;

  @override
  Future<Result<String>> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return Success(cred.user!.uid);
    } on FirebaseAuthException catch (e) {
      return Fail(AuthFailure(_messageFor(e.code)));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Fail(AuthFailure(_messageFor(e.code)));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Fail(AuthFailure(_messageFor(e.code)));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _auth.signOut();
      return const Success(null);
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteAuthAccount() async {
    try {
      await _auth.currentUser!.delete();
      return const Success(null);
    } on FirebaseAuthException catch (e) {
      return Fail(AuthFailure(_messageFor(e.code)));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  static String _messageFor(String code) => switch (code) {
        'email-already-in-use' => 'This email is already registered.',
        'invalid-email' => 'Please enter a valid email address.',
        'weak-password' => 'Password is too weak.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Invalid email or password.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'network-request-failed' => 'No internet connection.',
        'requires-recent-login' =>
          'Please log out and log in again, then retry.',
        _ => 'Something went wrong ($code).',
      };
}
