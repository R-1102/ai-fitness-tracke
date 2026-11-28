import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profile/domain/entities/user_profile.dart';
import '../../domain/auth_repository.dart';
import '../../../profile/domain/repositories/profile_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Monitors Firebase auth state and the user's profile to decide the app's
/// top-level route: Welcome, Profile Setup, or Home.
///
/// Form operations (sign-in, sign-up, profile save) are handled by screens
/// using repositories from DI, following the official flutter_bloc login
/// pattern. The auth stream automatically updates this BLoC after those
/// operations succeed.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
  })  : _authRepo = authRepository,
        _profileRepo = profileRepository,
        super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<_AuthUserChanged>(_onAuthUserChanged);
    on<_ProfileChanged>(_onProfileChanged);
    on<AuthSignOutRequested>(_onSignOut);
  }

  final AuthRepository _authRepo;
  final ProfileRepository _profileRepo;
  StreamSubscription<String?>? _authSub;
  StreamSubscription<UserProfile?>? _profileSub;

  void _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    _authSub?.cancel();
    _authSub = _authRepo.authStateChanges.listen(
      (uid) => add(_AuthUserChanged(uid)),
    );
  }

  void _onAuthUserChanged(_AuthUserChanged event, Emitter<AuthState> emit) {
    _profileSub?.cancel();
    _profileSub = null;

    final uid = event.uid;
    if (uid == null) {
      emit(const AuthUnauthenticated());
      return;
    }

    // Start watching the profile for this user.
    _profileSub = _profileRepo.watchProfile(uid).listen(
      (profile) => add(_ProfileChanged(uid, profile)),
    );
  }

  void _onProfileChanged(_ProfileChanged event, Emitter<AuthState> emit) {
    final profile = event.profile;
    if (profile == null || !profile.isComplete) {
      emit(AuthProfileIncomplete(
        profile ?? UserProfile(uid: event.uid, name: '', email: ''),
      ));
    } else {
      emit(AuthAuthenticated(profile));
    }
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepo.signOut();
    // Auth stream will fire and emit AuthUnauthenticated.
  }

  @override
  Future<void> close() {
    _authSub?.cancel();
    _profileSub?.cancel();
    return super.close();
  }
}
