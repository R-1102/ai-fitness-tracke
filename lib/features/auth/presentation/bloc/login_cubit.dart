import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/auth_repository.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({required AuthRepository authRepository})
      : _authRepo = authRepository,
        super(const LoginInitial());

  final AuthRepository _authRepo;

  Future<void> signIn({required String email, required String password}) async {
    emit(const LoginSubmitting());
    final result = await _authRepo.signIn(email: email, password: password);
    switch (result) {
      case Success():
        emit(const LoginSuccess());
      case Fail(:final failure):
        emit(LoginFailure(failure.message));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final result = await _authRepo.sendPasswordReset(email);
    switch (result) {
      case Success():
        emit(const LoginPasswordResetSent());
      case Fail(:final failure):
        emit(LoginFailure(failure.message));
    }
  }
}

sealed class LoginState extends Equatable {
  const LoginState();
  @override
  List<Object?> get props => [];
}

class LoginInitial extends LoginState {
  const LoginInitial();
}

class LoginSubmitting extends LoginState {
  const LoginSubmitting();
}

class LoginSuccess extends LoginState {
  const LoginSuccess();
}

class LoginPasswordResetSent extends LoginState {
  const LoginPasswordResetSent();
}

class LoginFailure extends LoginState {
  const LoginFailure(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
