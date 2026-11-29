part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Start listening to auth + profile streams. Dispatched once at app start.
class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// User requested sign-out.
class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

// ── Internal events (from stream subscriptions) ──────────────────────

class _AuthUserChanged extends AuthEvent {
  const _AuthUserChanged(this.uid);
  final String? uid;

  @override
  List<Object?> get props => [uid];
}

class _ProfileChanged extends AuthEvent {
  const _ProfileChanged(this.uid, this.profile);
  final String uid;
  final UserProfile? profile;

  @override
  List<Object?> get props => [uid, profile?.name, profile?.level, profile?.gender];
}
