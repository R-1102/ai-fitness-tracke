import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../workout/domain/entities/workout_session.dart';
import '../../../workout/domain/repositories/workout_repository.dart';

class SessionsCubit extends Cubit<SessionsState> {
  SessionsCubit({
    required WorkoutRepository workoutRepository,
    required String uid,
  }) : super(const SessionsLoading()) {
    _sub = workoutRepository.watchSessions(uid).listen(
          (sessions) => emit(SessionsLoaded(sessions)),
          onError: (Object e) => emit(SessionsError('$e')),
        );
  }

  StreamSubscription<List<WorkoutSession>>? _sub;

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}

sealed class SessionsState extends Equatable {
  const SessionsState();

  List<WorkoutSession> get sessions => const [];

  @override
  List<Object?> get props => [];
}

class SessionsLoading extends SessionsState {
  const SessionsLoading();
}

class SessionsLoaded extends SessionsState {
  const SessionsLoaded(this._sessions);
  final List<WorkoutSession> _sessions;

  @override
  List<WorkoutSession> get sessions => _sessions;

  @override
  List<Object?> get props => [_sessions];
}

class SessionsError extends SessionsState {
  const SessionsError(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
