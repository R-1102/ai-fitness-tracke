part of 'live_workout_bloc.dart';

sealed class LiveWorkoutEvent extends Equatable {
  const LiveWorkoutEvent();
  @override
  List<Object?> get props => [];
}

/// Dispatched once when the screen is created to initialize camera + ML.
class LiveWorkoutStarted extends LiveWorkoutEvent {
  const LiveWorkoutStarted();
}

/// User toggled pause / resume.
class LiveWorkoutPauseToggled extends LiveWorkoutEvent {
  const LiveWorkoutPauseToggled();
}

/// User pressed "Skip rest".
class LiveWorkoutRestSkipped extends LiveWorkoutEvent {
  const LiveWorkoutRestSkipped();
}

/// User pressed "Finish workout" or workout auto-completed.
class LiveWorkoutFinishRequested extends LiveWorkoutEvent {
  const LiveWorkoutFinishRequested();
}

/// User pressed the camera-switch button.
class LiveWorkoutCameraSwitched extends LiveWorkoutEvent {
  const LiveWorkoutCameraSwitched();
}

/// App went to background / returned to foreground.
class LiveWorkoutLifecycleChanged extends LiveWorkoutEvent {
  const LiveWorkoutLifecycleChanged(this.lifecycle);
  final AppLifecycleState lifecycle;
  @override
  List<Object?> get props => [lifecycle];
}

// ── Internal events ─────────────────────────────────────────────────

/// A camera frame was processed through the ML pipeline.
class _FrameProcessed extends LiveWorkoutEvent {
  const _FrameProcessed(this.workout, this.poseDetected);
  final WorkoutState workout;
  final bool poseDetected;
  @override
  List<Object?> get props => [workout.reps, workout.phase, poseDetected];
}

/// Periodic timer tick to advance countdown / rest / elapsed clock.
class _TimerTicked extends LiveWorkoutEvent {
  const _TimerTicked();
}
