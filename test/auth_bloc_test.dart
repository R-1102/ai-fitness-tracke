import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fitness_tracker/core/error/result.dart';
import 'package:fitness_tracker/features/auth/domain/auth_repository.dart';
import 'package:fitness_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:fitness_tracker/features/profile/domain/repositories/profile_repository.dart';
import 'package:fitness_tracker/features/workout/domain/entities/exercise.dart';
import 'package:fitness_tracker/features/profile/domain/entities/user_profile.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late MockAuthRepository authRepo;
  late MockProfileRepository profileRepo;
  late StreamController<String?> authStream;
  late StreamController<UserProfile?> profileStream;

  const uid = 'test-uid-123';
  const completeProfile = UserProfile(
    uid: uid,
    name: 'Test User',
    email: 'test@example.com',
    age: 25,
    weightKg: 70,
    heightCm: 175,
    gender: Gender.male,
    level: Level.intermediate,
  );
  const incompleteProfile = UserProfile(
    uid: uid,
    name: 'Test User',
    email: 'test@example.com',
    age: 25,
    weightKg: 70,
    heightCm: 175,
  );

  setUp(() {
    authRepo = MockAuthRepository();
    profileRepo = MockProfileRepository();
    authStream = StreamController<String?>.broadcast();
    profileStream = StreamController<UserProfile?>.broadcast();

    when(() => authRepo.authStateChanges).thenAnswer((_) => authStream.stream);
    when(() => profileRepo.watchProfile(any())).thenAnswer((_) => profileStream.stream);
    when(() => authRepo.signOut()).thenAnswer((_) async => const Success(null));
  });

  tearDown(() async {
    await authStream.close();
    await profileStream.close();
  });

  AuthBloc buildBloc() => AuthBloc(
        authRepository: authRepo,
        profileRepository: profileRepo,
      );

  group('AuthBloc', () {
    test('initial state is AuthInitial', () {
      final bloc = buildBloc();
      expect(bloc.state, const AuthInitial());
      bloc.close();
    });

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated when auth stream emits null',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future.delayed(Duration.zero);
        authStream.add(null);
      },
      wait: const Duration(milliseconds: 50),
      expect: () => [const AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthAuthenticated when user has complete profile',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future.delayed(Duration.zero);
        authStream.add(uid);
        await Future.delayed(const Duration(milliseconds: 20));
        profileStream.add(completeProfile);
      },
      wait: const Duration(milliseconds: 100),
      expect: () => [const AuthAuthenticated(completeProfile)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthProfileIncomplete when profile has no gender/level',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future.delayed(Duration.zero);
        authStream.add(uid);
        await Future.delayed(const Duration(milliseconds: 20));
        profileStream.add(incompleteProfile);
      },
      wait: const Duration(milliseconds: 100),
      expect: () => [const AuthProfileIncomplete(incompleteProfile)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthProfileIncomplete with stub when profile is null',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future.delayed(Duration.zero);
        authStream.add(uid);
        await Future.delayed(const Duration(milliseconds: 20));
        profileStream.add(null);
      },
      wait: const Duration(milliseconds: 100),
      expect: () => [
        const AuthProfileIncomplete(
          UserProfile(uid: uid, name: '', email: ''),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'transitions from incomplete to authenticated when profile completes',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future.delayed(Duration.zero);
        authStream.add(uid);
        await Future.delayed(const Duration(milliseconds: 20));
        profileStream.add(incompleteProfile);
        await Future.delayed(const Duration(milliseconds: 30));
        profileStream.add(completeProfile);
      },
      wait: const Duration(milliseconds: 150),
      expect: () => [
        const AuthProfileIncomplete(incompleteProfile),
        const AuthAuthenticated(completeProfile),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'sign out calls authRepo.signOut',
      build: buildBloc,
      seed: () => const AuthAuthenticated(completeProfile),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      verify: (_) => verify(() => authRepo.signOut()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'cancels profile subscription when user signs out',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future.delayed(Duration.zero);
        authStream.add(uid);
        await Future.delayed(const Duration(milliseconds: 20));
        profileStream.add(completeProfile);
        await Future.delayed(const Duration(milliseconds: 30));
        authStream.add(null);
      },
      wait: const Duration(milliseconds: 150),
      expect: () => [
        const AuthAuthenticated(completeProfile),
        const AuthUnauthenticated(),
      ],
    );
  });
}
