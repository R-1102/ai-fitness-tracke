import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/sign_up_use_case.dart';

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit({required SignUpUseCase signUpUseCase})
      : _signUp = signUpUseCase,
        super(const SignUpInitial());

  final SignUpUseCase _signUp;

  Future<void> submit({
    required String name,
    required String email,
    required String password,
    required int age,
    required double weightKg,
    required double heightCm,
  }) async {
    emit(const SignUpSubmitting());
    final result = await _signUp(
      name: name,
      email: email,
      password: password,
      age: age,
      weightKg: weightKg,
      heightCm: heightCm,
    );
    switch (result) {
      case Success():
        emit(const SignUpSuccess());
      case Fail(:final failure):
        emit(SignUpFailure(failure.message));
    }
  }
}

sealed class SignUpState extends Equatable {
  const SignUpState();
  @override
  List<Object?> get props => [];
}

class SignUpInitial extends SignUpState {
  const SignUpInitial();
}

class SignUpSubmitting extends SignUpState {
  const SignUpSubmitting();
}

class SignUpSuccess extends SignUpState {
  const SignUpSuccess();
}

class SignUpFailure extends SignUpState {
  const SignUpFailure(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
