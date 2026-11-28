import 'package:get_it/get_it.dart';

import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/sign_up_use_case.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/profile/data/profile_repository_impl.dart';
import '../features/profile/domain/repositories/profile_repository.dart';
import '../features/profile/domain/usecases/delete_account_use_case.dart';
import '../features/workout/data/repositories/workout_repository_impl.dart';
import '../features/workout/domain/repositories/workout_repository.dart';

/// Global service locator. Access registered dependencies with `sl<T>()`.
final sl = GetIt.instance;

/// Registers all dependencies. Called once during app bootstrap, before
/// `runApp`. Each phase of the migration will add registrations here.
Future<void> initDependencies() async {
  // ── Repositories ────────────────────────────────────────────────────
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl());
  sl.registerLazySingleton<ProfileRepository>(() => ProfileRepositoryImpl());
  sl.registerLazySingleton<WorkoutRepository>(() => WorkoutRepositoryImpl());

  // ── Use Cases ───────────────────────────────────────────────────────
  sl.registerFactory(() => SignUpUseCase(sl(), sl()));
  sl.registerFactory(() => DeleteAccountUseCase(sl(), sl()));

  // ── BLoCs ──────────────────────────────────────────────────────────
  sl.registerFactory(() => AuthBloc(
        authRepository: sl(),
        profileRepository: sl(),
      ));
}
