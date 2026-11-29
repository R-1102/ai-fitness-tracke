part of 'live_workout_bloc.dart';

sealed class LiveWorkoutState extends Equatable {
  const LiveWorkoutState();
  @override
  List<Object?> get props => [];
}

/// Camera and ML models are loading.
class LiveWorkoutLoading extends LiveWorkoutState {
  const LiveWorkoutLoading();
}

/// Workout is running (countdown, active, rest, or paused).
class LiveWorkoutRunning extends LiveWorkoutState {
  const LiveWorkoutRunning({
    required this.workout,
    required this.cameraReady,
    required this.poseDetected,
  });

  final WorkoutState workout;
  final bool cameraReady;
  final bool poseDetected;

  @override
  List<Object?> get props => [
        workout.phase,
        workout.reps,
        workout.correctReps,
        workout.wrongReps,
        workout.setIndex,
        workout.secondsLeft,
        workout.elapsed.inSeconds,
        workout.formOk,
        workout.feedback,
        workout.isPaused,
        workout.ignoredReps,
        cameraReady,
        poseDetected,
      ];
}

/// Unrecoverable error (camera denied, no camera, etc.).
class LiveWorkoutError extends LiveWorkoutState {
  const LiveWorkoutError(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

/// Workout finished — navigate to summary.
class LiveWorkoutCompleted extends LiveWorkoutState {
  const LiveWorkoutCompleted({required this.session, required this.saved});
  final WorkoutSession session;
  final bool saved;
  @override
  List<Object?> get props => [session.correctReps, session.wrongReps, saved];
}
