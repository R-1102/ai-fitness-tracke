import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

class ProfileFormCubit extends Cubit<ProfileFormState> {
  ProfileFormCubit({required ProfileRepository profileRepository})
      : _profileRepo = profileRepository,
        super(const ProfileFormInitial());

  final ProfileRepository _profileRepo;

  Future<void> saveProfile(UserProfile profile) async {
    emit(const ProfileFormSubmitting());
    final result = await _profileRepo.saveProfile(profile);
    switch (result) {
      case Success():
        emit(const ProfileFormSuccess());
      case Fail(:final failure):
        emit(ProfileFormFailure(failure.message));
    }
  }

  void reset() => emit(const ProfileFormInitial());
}

sealed class ProfileFormState extends Equatable {
  const ProfileFormState();
  @override
  List<Object?> get props => [];
}

class ProfileFormInitial extends ProfileFormState {
  const ProfileFormInitial();
}

class ProfileFormSubmitting extends ProfileFormState {
  const ProfileFormSubmitting();
}

class ProfileFormSuccess extends ProfileFormState {
  const ProfileFormSuccess();
}

class ProfileFormFailure extends ProfileFormState {
  const ProfileFormFailure(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
