import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/usecases/delete_account_use_case.dart';

class ProfileActionsCubit extends Cubit<ProfileActionsState> {
  ProfileActionsCubit({
    required ProfileRepository profileRepository,
    required DeleteAccountUseCase deleteAccountUseCase,
  })  : _profileRepo = profileRepository,
        _deleteAccount = deleteAccountUseCase,
        super(const ProfileActionsIdle());

  final ProfileRepository _profileRepo;
  final DeleteAccountUseCase _deleteAccount;

  Future<void> toggleVoiceCoaching(UserProfile profile, bool enabled) async {
    final result = await _profileRepo.saveProfile(
      profile.copyWith(voiceCoaching: enabled),
    );
    if (result case Fail(:final failure)) {
      emit(ProfileActionsFailure(failure.message));
      emit(const ProfileActionsIdle());
    }
  }

  Future<void> deleteAccount(String uid) async {
    emit(const ProfileActionsDeleting());
    final result = await _deleteAccount(uid);
    switch (result) {
      case Success():
        break; // Auth stream handles sign-out routing.
      case Fail(:final failure):
        emit(ProfileActionsFailure(failure.message));
        emit(const ProfileActionsIdle());
    }
  }
}

sealed class ProfileActionsState extends Equatable {
  const ProfileActionsState();
  @override
  List<Object?> get props => [];
}

class ProfileActionsIdle extends ProfileActionsState {
  const ProfileActionsIdle();
}

class ProfileActionsDeleting extends ProfileActionsState {
  const ProfileActionsDeleting();
}

class ProfileActionsFailure extends ProfileActionsState {
  const ProfileActionsFailure(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
