import 'dart:async';

import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/ml/camera_pose_source.dart';
import '../../data/ml/model_loader.dart';
import '../../data/ml/pose_frame.dart';
import '../../data/ml/workout_engine.dart';
import '../../data/voice_coach.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/repositories/workout_repository.dart';
import '../../../../core/error/result.dart';

part 'live_workout_event.dart';
part 'live_workout_state.dart';

class LiveWorkoutBloc extends Bloc<LiveWorkoutEvent, LiveWorkoutState> {
  LiveWorkoutBloc({
    required this.exercise,
    required this.level,
    required this.weightKg,
    required this.uid,
    required this.voiceCoachingEnabled,
    required WorkoutRepository workoutRepository,
  })  : _repo = workoutRepository,
        super(const LiveWorkoutLoading()) {
    on<LiveWorkoutStarted>(_onStarted);
    on<_FrameProcessed>(_onFrameProcessed);
    on<_TimerTicked>(_onTimerTicked);
    on<LiveWorkoutPauseToggled>(_onPauseToggled);
    on<LiveWorkoutRestSkipped>(_onRestSkipped);
    on<LiveWorkoutFinishRequested>(_onFinishRequested);
    on<LiveWorkoutCameraSwitched>(_onCameraSwitched);
    on<LiveWorkoutLifecycleChanged>(_onLifecycleChanged);
  }

  final Exercise exercise;
  final Level level;
  final double weightKg;
  final String uid;
  final bool voiceCoachingEnabled;
  final WorkoutRepository _repo;

  // ── Resources (not part of equatable state) ───────────────────────
  final CameraPoseSource _poseSource = CameraPoseSource();
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  CameraLensDirection _lens = CameraLensDirection.front;
  PoseWorkoutPipeline? _pipeline;
  PoseFrame? _frame;
  Timer? _ticker;
  VoiceCoach? _coach;
  bool _processing = false;
  bool _finished = false;
  WorkoutState? _prevWorkout;

  /// For the [CameraPreview] widget.
  CameraController? get cameraController => _controller;

  /// For the [PosePainter] overlay.
  PoseFrame? get currentFrame => _frame;

  /// Whether the active camera is front-facing (determines mirror mode).
  bool get isMirrored =>
      _controller?.description.lensDirection == CameraLensDirection.front;

  // ── Event handlers ────────────────────────────────────────────────

  Future<void> _onStarted(
    LiveWorkoutStarted event,
    Emitter<LiveWorkoutState> emit,
  ) async {
    _coach = VoiceCoach(enabled: voiceCoachingEnabled);
    try {
      await _coach!.init();
      _pipeline =
          await ModelLoader.instance.pipelineFor(exercise, level);
      _cameras = await availableCameras();
      await _initCamera();
      _pipeline!.engine.start();
      _coach!.say('Get ready');
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!isClosed) add(const _TimerTicked());
      });
      emit(LiveWorkoutRunning(
        workout: _pipeline!.engine.state,
        cameraReady: true,
        poseDetected: false,
      ));
    } on CameraException catch (e) {
      final msg = e.code == 'CameraAccessDenied'
          ? 'Camera permission is required. Enable it in Settings.'
          : 'Camera error: ${e.description}';
      emit(LiveWorkoutError(msg));
    } catch (e) {
      emit(LiveWorkoutError('Could not start workout: $e'));
    }
  }

  Future<void> _onFrameProcessed(
    _FrameProcessed event,
    Emitter<LiveWorkoutState> emit,
  ) async {
    _speakCues(event.workout);
    if (event.workout.phase == WorkoutPhase.completed && !_finished) {
      await _doFinish(emit);
      return;
    }
    emit(LiveWorkoutRunning(
      workout: event.workout,
      cameraReady: _controller?.value.isInitialized ?? false,
      poseDetected: event.poseDetected,
    ));
  }

  Future<void> _onTimerTicked(
    _TimerTicked event,
    Emitter<LiveWorkoutState> emit,
  ) async {
    final pipeline = _pipeline;
    if (pipeline == null || _finished) return;
    final workout = pipeline.engine.tick();
    _speakCues(workout);
    if (workout.phase == WorkoutPhase.completed && !_finished) {
      await _doFinish(emit);
      return;
    }
    final poseDetected =
        state is LiveWorkoutRunning && (state as LiveWorkoutRunning).poseDetected;
    emit(LiveWorkoutRunning(
      workout: workout,
      cameraReady: _controller?.value.isInitialized ?? false,
      poseDetected: poseDetected,
    ));
  }

  void _onPauseToggled(
    LiveWorkoutPauseToggled event,
    Emitter<LiveWorkoutState> emit,
  ) {
    final engine = _pipeline?.engine;
    if (engine == null) return;
    engine.isPaused ? engine.resume() : engine.pause();
    final poseDetected =
        state is LiveWorkoutRunning && (state as LiveWorkoutRunning).poseDetected;
    emit(LiveWorkoutRunning(
      workout: engine.state,
      cameraReady: _controller?.value.isInitialized ?? false,
      poseDetected: poseDetected,
    ));
  }

  void _onRestSkipped(
    LiveWorkoutRestSkipped event,
    Emitter<LiveWorkoutState> emit,
  ) {
    final engine = _pipeline?.engine;
    if (engine == null) return;
    engine.skipRest();
    emit(LiveWorkoutRunning(
      workout: engine.state,
      cameraReady: _controller?.value.isInitialized ?? false,
      poseDetected: false,
    ));
  }

  Future<void> _onFinishRequested(
    LiveWorkoutFinishRequested event,
    Emitter<LiveWorkoutState> emit,
  ) async {
    await _doFinish(emit);
  }

  Future<void> _onCameraSwitched(
    LiveWorkoutCameraSwitched event,
    Emitter<LiveWorkoutState> emit,
  ) async {
    _lens = _lens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    await _stopCamera();
    try {
      await _initCamera();
    } on CameraException catch (e) {
      debugPrint('Camera switch failed: $e');
    }
    if (state is LiveWorkoutRunning) {
      emit(LiveWorkoutRunning(
        workout: (state as LiveWorkoutRunning).workout,
        cameraReady: _controller?.value.isInitialized ?? false,
        poseDetected: false,
      ));
    }
  }

  Future<void> _onLifecycleChanged(
    LiveWorkoutLifecycleChanged event,
    Emitter<LiveWorkoutState> emit,
  ) async {
    if (_finished || _pipeline == null) return;
    final lifecycle = event.lifecycle;
    if (lifecycle == AppLifecycleState.inactive ||
        lifecycle == AppLifecycleState.paused) {
      _pipeline!.engine.pause();
      await _stopCamera();
      if (state is LiveWorkoutRunning) {
        emit(LiveWorkoutRunning(
          workout: _pipeline!.engine.state,
          cameraReady: false,
          poseDetected: false,
        ));
      }
    } else if (lifecycle == AppLifecycleState.resumed &&
        _controller == null) {
      try {
        await _initCamera();
        if (state is LiveWorkoutRunning) {
          emit(LiveWorkoutRunning(
            workout: (state as LiveWorkoutRunning).workout,
            cameraReady: true,
            poseDetected: false,
          ));
        }
      } catch (e) {
        debugPrint('Camera resume failed: $e');
      }
    }
  }

  // ── Camera ────────────────────────────────────────────────────────

  Future<void> _initCamera() async {
    if (_cameras.isEmpty) {
      throw CameraException('NoCamera', 'No camera found on this device');
    }
    final camera = _cameras.firstWhere(
      (c) => c.lensDirection == _lens,
      orElse: () => _cameras.first,
    );
    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: CameraPoseSource.imageFormatGroup,
    );
    _controller = controller;
    await controller.initialize();
    await controller.startImageStream(_onImage);
  }

  Future<void> _stopCamera() async {
    final c = _controller;
    _controller = null;
    if (c == null) return;
    if (c.value.isStreamingImages) await c.stopImageStream();
    await c.dispose();
  }

  /// Called on every camera frame. Runs ML inference and feeds the result
  /// into the event stream. Rate-limited via [_processing] flag.
  Future<void> _onImage(CameraImage image) async {
    final controller = _controller;
    final pipeline = _pipeline;
    if (_processing || controller == null || pipeline == null || _finished || isClosed) {
      return;
    }
    _processing = true;
    try {
      final frame = await _poseSource.detect(image, controller);
      _frame = frame;
      final workout = pipeline.process(frame);
      if (!isClosed) add(_FrameProcessed(workout, frame != null));
    } catch (e) {
      debugPrint('Frame error: $e');
    } finally {
      _processing = false;
    }
  }

  // ── Voice coaching ────────────────────────────────────────────────

  void _speakCues(WorkoutState next) {
    final prev = _prevWorkout;
    _prevWorkout = next;
    final coach = _coach;
    if (coach == null || prev == null) return;

    if (next.correctReps > prev.correctReps) {
      coach.rep(next.reps == 0 ? next.targetReps : next.reps);
    }
    if (next.wrongReps > prev.wrongReps) {
      coach.cue(next.feedback ?? 'Check your form');
    }
    if (next.ignoredReps > prev.ignoredReps) {
      coach.cue(next.feedback ?? 'That rep was not counted');
    }
    if (prev.phase != next.phase) {
      switch (next.phase) {
        case WorkoutPhase.active:
          coach.say(
            prev.phase == WorkoutPhase.countdown ? 'Go!' : 'Next set. Go!',
            interrupt: false,
          );
        case WorkoutPhase.rest:
          coach.say(
            'Set complete. Rest ${next.secondsLeft} seconds.',
            interrupt: false,
          );
        case WorkoutPhase.completed:
          coach.say('Workout complete. Great job!', interrupt: false);
        case WorkoutPhase.countdown:
          break;
      }
    }
  }

  // ── Finish & persist ──────────────────────────────────────────────

  Future<void> _doFinish(Emitter<LiveWorkoutState> emit) async {
    if (_finished) return;
    _finished = true;
    _ticker?.cancel();
    final engine = _pipeline?.engine;
    await _stopCamera();
    if (engine == null) return;
    engine.finish();

    final session = WorkoutSession(
      exerciseId: exercise.id,
      level: level,
      correctReps: engine.correctReps,
      wrongReps: engine.wrongReps,
      completedSets: engine.completedSets,
      duration: engine.elapsed,
      calories: exercise.caloriesFor(engine.elapsed, weightKg),
      createdAt: DateTime.now(),
      sets: engine.setResults,
    );

    final saved = session.totalReps > 0;
    if (saved) {
      unawaited(
        _repo.saveSession(uid, session).then((result) {
          if (result case Fail(:final failure)) {
            debugPrint('Saving session failed: ${failure.message}');
          }
        }),
      );
    }
    emit(LiveWorkoutCompleted(session: session, saved: saved));
  }

  // ── Cleanup ───────────────────────────────────────────────────────

  @override
  Future<void> close() async {
    _ticker?.cancel();
    await _stopCamera();
    await _poseSource.close();
    await _coach?.dispose();
    return super.close();
  }
}
