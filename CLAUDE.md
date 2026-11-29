# Fitness Tracker — Project Guidelines

## Overview

AI fitness coach that counts reps and checks form in real time using on-device
pose estimation (Google ML Kit) and custom-trained Keras models (~19k params
each, converted to pure Dart JSON inference). Firebase Auth + Cloud Firestore
backend. 4 exercises: push-ups, squats, hammer curls, barbell curls.

## Architecture

**Feature-First Clean Architecture with MVI using Flutter BLoC.**

```
lib/
├── main.dart                     # Bootstrap: DI → Firebase → runApp
├── app/
│   ├── app.dart                  # MaterialApp + BlocProvider<AuthBloc>
│   └── di.dart                   # GetIt service locator
├── core/
│   ├── error/                    # AppFailure sealed hierarchy + Result<T>
│   │   ├── failures.dart
│   │   └── result.dart
│   ├── theme.dart                # Design tokens (AppColors, AppRadius, buildTheme)
│   ├── motion.dart               # Animation widgets & constants
│   └── validators.dart           # Form validation helpers
├── shared/widgets/               # Cross-feature UI components
│   ├── scope.dart                # ProfileScope, SessionsScope InheritedWidgets
│   ├── ui.dart                   # Buttons, cards, tiles, etc.
│   ├── pose_animation.dart       # PoseLoop, ExerciseGlyph stick-figure widgets
│   └── pose_painter.dart         # PosePainter skeleton overlay
└── features/
    ├── auth/
    │   ├── data/                  # AuthRepositoryImpl (Firebase Auth)
    │   ├── domain/                # AuthRepository (abstract), SignUpUseCase
    │   └── presentation/
    │       ├── bloc/              # AuthBloc, LoginCubit, SignUpCubit
    │       └── screens/           # AuthGate, Welcome, Login, Signup, ProfileSetup
    ├── workout/
    │   ├── data/
    │   │   ├── ml/                # PoseClassifier, FormAnalyzers, RepValidators,
    │   │   │                      # WorkoutEngine, ModelLoader, CameraPoseSource
    │   │   ├── repositories/      # WorkoutRepositoryImpl (Firestore)
    │   │   └── voice_coach.dart   # VoiceCoach (TTS, throttled cues)
    │   ├── domain/
    │   │   ├── entities/          # Exercise, WorkoutSession, WorkoutStats
    │   │   └── repositories/      # WorkoutRepository (abstract)
    │   └── presentation/
    │       ├── bloc/              # LiveWorkoutBloc (camera, ML, engine, voice)
    │       └── screens/           # Workouts, ExerciseDetail, LiveWorkout, Summary
    ├── profile/
    │   ├── data/                  # ProfileRepositoryImpl (Firestore)
    │   ├── domain/
    │   │   ├── entities/          # UserProfile, Gender enum
    │   │   ├── repositories/      # ProfileRepository (abstract)
    │   │   └── usecases/          # DeleteAccountUseCase
    │   └── presentation/
    │       ├── bloc/              # ProfileFormCubit, ProfileActionsCubit
    │       └── screens/           # ProfileScreen, EditProfileScreen
    ├── progress/
    │   └── presentation/screens/  # ProgressScreen (stats, heatmap, history)
    └── home/
        └── presentation/
            ├── bloc/              # SessionsCubit (workout history stream)
            └── screens/           # HomeShell (AppNavBar), HomeScreen (dashboard)
```

Each feature has up to three layers:

```
presentation/ → domain/ ← data/
  BLoC            Entities      DataSources
  Screens         Repos (abs)   Repos (impl)
  Widgets         UseCases      Firebase/ML Kit
```

### Dependency Rules

- **Domain** has ZERO dependencies on Flutter, Firebase, or external packages.
  Entities are plain Dart classes. Repositories are abstract interfaces.
- **Data** implements Domain interfaces. Depends on Firebase, ML Kit, etc.
- **Presentation** depends on Domain (use cases, entities) and flutter_bloc.
  Never imports from Data directly.
- Features may depend on other features' **domain** layer only.
- `core/` and `shared/` have no feature dependencies.
- **Cross-feature entities**: `UserProfile` lives in `profile/domain/entities`,
  `Exercise`/`WorkoutSession`/`WorkoutStats` in `workout/domain/entities`.
  Other features import these via domain-layer cross-feature imports.

### MVI Pattern (via flutter_bloc)

- **Intent** → BLoC Event classes (user actions, system triggers)
- **Model** → BLoC State classes (immutable, extends Equatable)
- **View** → Widgets (BlocBuilder renders state, dispatches events)

### Error Handling

Use `Result<T>` (sealed class: `Success<T>` | `Fail<T>`) for operations that
can fail. Never throw exceptions across layer boundaries. Pattern match:

```dart
switch (result) {
  case Success(:final data) => handleData(data),
  case Fail(:final failure) => handleError(failure.message),
}
```

### Dependency Injection

`GetIt` service locator in `lib/app/di.dart`. Access with `sl<T>()`.
Register: abstract repo → concrete impl (lazy singleton),
use cases (factory), BLoCs (factory).

## Commands

```bash
flutter analyze              # Lint check (zero warnings expected)
flutter test                 # Run all tests
flutter run                  # Run on connected device/emulator
flutterfire configure        # Regenerate Firebase config (requires Firebase CLI)
firebase deploy --only firestore:rules  # Deploy security rules
python tools/convert_models.py          # Keras .h5 → JSON + test fixtures
```

## Key Conventions

- **Dart 3.6+**: Use sealed classes, pattern matching, records. No dartz/fpdart.
- **Equatable**: All BLoC states and events extend Equatable.
- **Naming**: BLoC files follow `feature_bloc.dart`, `feature_event.dart`,
  `feature_state.dart` convention.
- **Models**: Entities are immutable with `copyWith`, `fromMap`, `toMap`.
  Firestore serialization lives in the Data layer (or entity `toMap`/`fromMap`
  for simple cases).
- **BLoCs/Cubits**: Each feature provides its own BLoC or Cubit for state
  management. Complex state machines use Bloc with events (LiveWorkoutBloc).
  Simple form/action flows use Cubit (LoginCubit, SignUpCubit,
  ProfileFormCubit, ProfileActionsCubit, SessionsCubit). Screens are split
  into an outer StatelessWidget (provides BlocProvider) and an inner view
  widget (uses BlocBuilder/BlocListener). Screens never call repositories
  directly — all side effects go through BLoCs/Cubits.
- **Testing**: ML pipeline has unit tests (pose_classifier, workout_engine).
  AuthBloc has unit tests with mocktail + bloc_test.
  BLoC tests mock repositories. Widget tests use `BlocProvider` with mock BLoCs.
- **No overengineering**: Skip use cases that only delegate to a single
  repository method with no additional logic. Prefer simple, direct code.
- **Fonts**: Plus Jakarta Sans (5 weights: 400–800).
- **Design tokens**: `AppColors`, `AppRadius` in `core/theme.dart`.
- **Animations**: `Motion` class in `core/motion.dart`. Respect OS reduce-motion.

## ML Pipeline

Camera → ML Kit (33 landmarks) → normalize to nose → Keras model (pure Dart)
→ up/down stage → form analyzer + rep validator → workout engine → UI + voice

Models live in `assets/models/*.json`. Training scripts in `ml/training/`.
Conversion tool: `tools/convert_models.py`.

## Firebase

- Project: `fitness-tracker-33c36`
- Firestore: `users/{uid}` profile + `users/{uid}/sessions/{id}` workouts
- Security: per-user read/write isolation (see `firestore.rules`)
- Config files are git-ignored — run `flutterfire configure` after clone
