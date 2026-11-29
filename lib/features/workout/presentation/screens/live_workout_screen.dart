import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di.dart';
import '../../../../core/motion.dart';
import '../../../../core/theme.dart';
import '../../data/ml/form_analyzers.dart';
import '../../data/ml/workout_engine.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/repositories/workout_repository.dart';
import '../bloc/live_workout_bloc.dart';
import '../../../../shared/widgets/scope.dart';
import '../../../../shared/widgets/pose_painter.dart';
import '../../../../shared/widgets/ui.dart';
import 'workout_summary_screen.dart';

/// Real-time workout: camera -> ML Kit pose -> trained models -> rep counter.
class LiveWorkoutScreen extends StatelessWidget {
  const LiveWorkoutScreen(
      {super.key, required this.exercise, required this.level});

  final Exercise exercise;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final profile = ProfileScope.of(context);
    return BlocProvider(
      create: (_) => LiveWorkoutBloc(
        exercise: exercise,
        level: level,
        weightKg: profile.weightKg ?? 70,
        uid: profile.uid,
        voiceCoachingEnabled: profile.voiceCoaching,
        workoutRepository: sl<WorkoutRepository>(),
      )..add(const LiveWorkoutStarted()),
      child: const _LiveWorkoutView(),
    );
  }
}

class _LiveWorkoutView extends StatefulWidget {
  const _LiveWorkoutView();

  @override
  State<_LiveWorkoutView> createState() => _LiveWorkoutViewState();
}

class _LiveWorkoutViewState extends State<_LiveWorkoutView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context
        .read<LiveWorkoutBloc>()
        .add(LiveWorkoutLifecycleChanged(state));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LiveWorkoutBloc, LiveWorkoutState>(
      listenWhen: (_, c) => c is LiveWorkoutCompleted,
      listener: (context, state) {
        if (state is LiveWorkoutCompleted) {
          Navigator.of(context).pushReplacement(
            scopedRoute(
              context,
              WorkoutSummaryScreen(
                session: state.session,
                saved: state.saved,
                fromWorkout: true,
              ),
            ),
          );
        }
      },
      child: BlocBuilder<LiveWorkoutBloc, LiveWorkoutState>(
        builder: (context, state) {
          final bloc = context.read<LiveWorkoutBloc>();
          return Scaffold(
            backgroundColor: const Color(0xFFC9CFD8),
            body: switch (state) {
              LiveWorkoutError(:final message) =>
                _ErrorView(message: message),
              LiveWorkoutLoading() => const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.ink)),
              LiveWorkoutCompleted() =>
                const SizedBox.shrink(), // navigating away
              LiveWorkoutRunning(:final workout, :final poseDetected) =>
                _RunningBody(
                  bloc: bloc,
                  workout: workout,
                  poseDetected: poseDetected,
                ),
            },
          );
        },
      ),
    );
  }
}

class _RunningBody extends StatelessWidget {
  const _RunningBody({
    required this.bloc,
    required this.workout,
    required this.poseDetected,
  });

  final LiveWorkoutBloc bloc;
  final WorkoutState workout;
  final bool poseDetected;

  @override
  Widget build(BuildContext context) {
    final controller = bloc.cameraController;
    final countingDown = workout.phase == WorkoutPhase.countdown;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (controller != null && controller.value.isInitialized)
          _CameraPreview(bloc: bloc, controller: controller, workout: workout)
        else
          const Center(
              child: CircularProgressIndicator(color: AppColors.ink)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    SquareIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close workout',
                      background:
                          Colors.white.withValues(alpha: 0.92),
                      bordered: false,
                      onPressed: () =>
                          Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    _TrackingPill(found: poseDetected),
                    const Spacer(),
                    SquareIconButton(
                      icon: Icons.cameraswitch_outlined,
                      tooltip: 'Switch camera',
                      background:
                          Colors.white.withValues(alpha: 0.92),
                      bordered: false,
                      onPressed: () => bloc
                          .add(const LiveWorkoutCameraSwitched()),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _FeedbackPill(
                    state: workout,
                    personVisible: poseDetected),
                if (countingDown)
                  Expanded(
                      child: _Countdown(
                          seconds: workout.secondsLeft)),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: _BottomSheet(
            exercise: bloc.exercise,
            level: bloc.level,
            state: workout,
            onPause: () =>
                bloc.add(const LiveWorkoutPauseToggled()),
            onFinish: () =>
                bloc.add(const LiveWorkoutFinishRequested()),
            onSkipRest: () =>
                bloc.add(const LiveWorkoutRestSkipped()),
          ),
        ),
      ],
    );
  }
}

class _CameraPreview extends StatelessWidget {
  const _CameraPreview({
    required this.bloc,
    required this.controller,
    required this.workout,
  });

  final LiveWorkoutBloc bloc;
  final CameraController controller;
  final WorkoutState workout;

  @override
  Widget build(BuildContext context) {
    final size = controller.value.previewSize!;
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: size.height,
        height: size.width,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(controller),
            CustomPaint(
              painter: PosePainter(
                frame: bloc.currentFrame,
                formOk: workout.formOk,
                mirror: bloc.isMirrored,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Presentational sub-widgets (unchanged from original) ────────────

class _TrackingPill extends StatelessWidget {
  const _TrackingPill({required this.found});
  final bool found;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        PulseDot(color: found ? AppColors.live : AppColors.subtle),
        const SizedBox(width: 8),
        AnimatedSwitcher(
          duration: Motion.fast,
          child: Text(
            found ? 'Tracking · 33 points' : 'Finding you…',
            key: ValueKey(found),
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}

class _FeedbackPill extends StatelessWidget {
  const _FeedbackPill(
      {required this.state, required this.personVisible});
  final WorkoutState state;
  final bool personVisible;

  @override
  Widget build(BuildContext context) {
    final s = state;
    var (bg, fg, dot, text) = (Colors.white, AppColors.ink,
        AppColors.live, 'Good form — keep going');
    if (s.phase == WorkoutPhase.countdown) {
      (bg, fg, dot, text) = (Colors.white, AppColors.ink,
          AppColors.accent, 'Get in position');
    } else if (s.isPaused) {
      (bg, fg, dot, text) = (AppColors.ink, Colors.white,
          Colors.white, 'Paused');
    } else if (s.phase == WorkoutPhase.rest) {
      (bg, fg, dot, text) = (AppColors.successSoft,
          AppColors.successText, AppColors.success,
          'Nice set! Catch your breath');
    } else if (!personVisible) {
      (bg, fg, dot, text) = (Colors.white, AppColors.ink,
          AppColors.subtle,
          'Step back so your whole body is visible');
    } else if (!s.formOk) {
      (bg, fg, dot, text) = (AppColors.warn, Colors.white,
          Colors.white, s.feedback ?? 'Check your form');
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F0E1B2C),
              blurRadius: 14,
              offset: Offset(0, 4))
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(color: dot, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Flexible(
          child: AnimatedSwitcher(
            duration: Motion.fast,
            child: Text(text,
                key: ValueKey(text),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: fg)),
          ),
        ),
      ]),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.seconds});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(
                scale: Tween(begin: 1.5, end: 1.0).animate(
                    CurvedAnimation(
                        parent: a, curve: Motion.curve)),
                child: child),
          ),
          child: Text('$seconds',
              key: ValueKey(seconds),
              style: const TextStyle(
                  fontSize: 120,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: AppColors.ink)),
        ),
        const SizedBox(height: 8),
        const Text('Step back into the frame',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF33415A))),
        const SizedBox(height: 120),
      ],
    );
  }
}

class _BottomSheet extends StatelessWidget {
  const _BottomSheet({
    required this.exercise,
    required this.level,
    required this.state,
    required this.onPause,
    required this.onFinish,
    required this.onSkipRest,
  });

  final Exercise exercise;
  final Level level;
  final WorkoutState state;
  final VoidCallback onPause;
  final VoidCallback onFinish;
  final VoidCallback onSkipRest;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final resting = s.phase == WorkoutPhase.rest;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet)),
        boxShadow: [
          BoxShadow(
              color: Color(0x140E1B2C),
              blurRadius: 24,
              offset: Offset(0, -8))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                      color: const Color(0xFFD8DDE5),
                      borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 16),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Motion.curve,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: resting
                      ? _RestView(
                          key: const ValueKey('rest'),
                          state: s,
                          onSkip: onSkipRest,
                          onFinish: onFinish)
                      : _ActiveView(
                          key: const ValueKey('active'),
                          exercise: exercise,
                          level: level,
                          state: s,
                          onPause: onPause,
                          onFinish: onFinish),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveView extends StatelessWidget {
  const _ActiveView(
      {super.key,
      required this.exercise,
      required this.level,
      required this.state,
      required this.onPause,
      required this.onFinish});

  final Exercise exercise;
  final Level level;
  final WorkoutState state;
  final VoidCallback onPause;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final target = s.targetReps;
    final reps = s.reps;
    final wrong = s.wrongReps;
    final stage = s.phase == WorkoutPhase.countdown
        ? 'Ready'
        : (s.stage == MoveStage.up ? 'Up' : 'Down');
    final secs = s.elapsed.inSeconds;
    final time =
        '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    final paused = s.isPaused;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise.name,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    Text(
                        '${level.label} · Set ${s.currentSetNumber} of ${s.totalSets} · $stage',
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted)),
                  ]),
            ),
            Text(time,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF33415A),
                    fontFeatures: [FontFeature.tabularFigures()])),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, a) => ScaleTransition(
                scale: Tween(begin: 0.6, end: 1.0).animate(
                    CurvedAnimation(
                        parent: a, curve: Curves.easeOutBack)),
                child: FadeTransition(opacity: a, child: child),
              ),
              child: Text('$reps',
                  key: ValueKey(reps),
                  style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w800,
                      height: 0.95,
                      letterSpacing: -2)),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('/ $target reps',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted)),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AnimatedSwitcher(
                duration: Motion.fast,
                child: Text(
                  wrong == 0 ? 'No issues' : '$wrong to fix',
                  key: ValueKey(wrong),
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: wrong == 0
                          ? AppColors.success
                          : AppColors.warn),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < target; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i < reps
                        ? AppColors.accent
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
                child: SecondaryButton(
                    label: paused ? 'Resume' : 'Pause',
                    icon: paused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    onPressed: onPause)),
            const SizedBox(width: 10),
            Expanded(
                flex: 2,
                child: PrimaryButton(
                    label: 'Finish workout',
                    color: AppColors.ink,
                    onPressed: onFinish)),
          ],
        ),
      ],
    );
  }
}

class _RestView extends StatelessWidget {
  const _RestView(
      {super.key,
      required this.state,
      required this.onSkip,
      required this.onFinish});
  final WorkoutState state;
  final VoidCallback onSkip;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (_, v, child) =>
              Transform.scale(scale: v, child: child),
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded,
                size: 34, color: AppColors.success),
          ),
        ),
        const SizedBox(height: 12),
        Text('Set ${state.setIndex} complete!',
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          '${state.correctReps} good reps so far · next set in ${state.secondsLeft} s',
          style: const TextStyle(
              fontSize: 14, color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
                child: SecondaryButton(
                    label: 'Finish', onPressed: onFinish)),
            const SizedBox(width: 10),
            Expanded(
                child: PrimaryButton(
                    label: 'Skip rest', onPressed: onSkip)),
          ],
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SoftIcon(
                  icon: Icons.videocam_off_outlined, size: 64),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 24),
              SecondaryButton(
                  label: 'Go back',
                  onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      );
}
