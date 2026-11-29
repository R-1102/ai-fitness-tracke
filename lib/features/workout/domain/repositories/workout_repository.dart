import '../../../../core/error/result.dart';
import '../entities/workout_session.dart';

/// Contract for workout session persistence.
abstract class WorkoutRepository {
  /// Saves a completed workout session.
  Future<Result<void>> saveSession(String uid, WorkoutSession session);

  /// Real-time stream of the user's workout history (newest first).
  Stream<List<WorkoutSession>> watchSessions(String uid, {int limit = 100});
}
