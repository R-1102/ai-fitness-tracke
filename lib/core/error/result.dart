import 'failures.dart';

/// A value that is either a [Success] holding data or a [Fail] holding an
/// [AppFailure]. Prefer this over throwing exceptions across layer boundaries.
///
/// ```dart
/// final result = await signIn(email, password);
/// switch (result) {
///   case Success(:final data) => goHome(data),
///   case Fail(:final failure) => showError(failure.message),
/// }
/// ```
sealed class Result<T> {
  const Result();

  /// True when this is a [Success].
  bool get isSuccess => this is Success<T>;

  /// The data if [Success], otherwise null.
  T? get dataOrNull => switch (this) {
        Success(:final data) => data,
        Fail() => null,
      };

  /// The failure if [Fail], otherwise null.
  AppFailure? get failureOrNull => switch (this) {
        Success() => null,
        Fail(:final failure) => failure,
      };
}

/// Operation succeeded with [data].
class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;

  @override
  String toString() => 'Success($data)';
}

/// Operation failed with [failure].
class Fail<T> extends Result<T> {
  const Fail(this.failure);
  final AppFailure failure;

  @override
  String toString() => 'Fail($failure)';
}
