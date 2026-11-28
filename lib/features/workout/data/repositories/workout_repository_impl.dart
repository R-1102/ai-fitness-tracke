import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/repositories/workout_repository.dart';

/// Firestore implementation of [WorkoutRepository].
///
/// Layout: `users/{uid}/sessions/{id}` stores each workout.
class WorkoutRepositoryImpl implements WorkoutRepository {
  WorkoutRepositoryImpl([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _sessions(String uid) =>
      _db.collection('users').doc(uid).collection('sessions');

  @override
  Future<Result<void>> saveSession(String uid, WorkoutSession session) async {
    try {
      await _sessions(uid).add(session.toMap());
      return const Success(null);
    } on FirebaseException catch (e) {
      return Fail(StorageFailure(e.message ?? 'Failed to save workout'));
    } catch (e) {
      return Fail(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Stream<List<WorkoutSession>> watchSessions(String uid, {int limit = 100}) =>
      _sessions(uid)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((q) => q.docs.map(WorkoutSession.fromDoc).toList());
}
