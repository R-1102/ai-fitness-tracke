part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state before auth check completes.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// No user is signed in.
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// User is signed in and profile is complete.
class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.profile);
  final UserProfile profile;

  @override
  List<Object?> get props => [
        profile.uid,
        profile.name,
        profile.level,
        profile.gender,
        profile.voiceCoaching,
        profile.weightKg,
        profile.heightCm,
        profile.age,
      ];
}

/// User is signed in but profile is missing gender or level.
class AuthProfileIncomplete extends AuthState {
  const AuthProfileIncomplete(this.profile);
  final UserProfile profile;

  @override
  List<Object?> get props => [profile.uid];
}
