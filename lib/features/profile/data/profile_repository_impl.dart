import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/result.dart';
import '../domain/entities/user_profile.dart';
import '../domain/repositories/profile_repository.dart';

/// Firestore implementation of [ProfileRepository].
///
/// Layout: `users/{uid}` stores the profile document.
/// Sessions subcollection is also deleted via [deleteAllData].
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _userDoc(uid).snapshots().map(
            (snap) =>
                snap.exists ? UserProfile.fromMap(uid, snap.data()!) : null,
          );

  @override
  Future<Result<void>> saveProfile(UserProfile profile) async {
    try {
      await _userDoc(profile.uid).set(
        {...profile.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
      return const Success(null);
    } on FirebaseException catch (e) {
      return Fail(StorageFailure(e.message ?? 'Failed to save profile'));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> deleteAllData(String uid) async {
    try {
      final sessions = await _userDoc(uid).collection('sessions').get();
      final batch = _db.batch();
      for (final doc in sessions.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(_userDoc(uid));
      await batch.commit();
      return const Success(null);
    } on FirebaseException catch (e) {
      return Fail(StorageFailure(e.message ?? 'Failed to delete data'));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }
}
