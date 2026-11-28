/// Domain-layer failure types. Use these instead of throwing exceptions
/// across layer boundaries.
///
/// Pattern-match with `switch` for exhaustive handling:
/// ```dart
/// switch (failure) {
///   case AuthFailure(:final message) => showError(message),
///   case NetworkFailure() => showOffline(),
///   ...
/// }
/// ```
sealed class AppFailure {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Authentication or authorization errors (sign-in, sign-up, token expiry).
class AuthFailure extends AppFailure {
  const AuthFailure(super.message);
}

/// Firestore / local-storage read/write errors.
class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

/// No internet or server unreachable.
class NetworkFailure extends AppFailure {
  const NetworkFailure([super.message = 'No internet connection']);
}

/// Camera, ML Kit, or model-loading errors.
class DeviceFailure extends AppFailure {
  const DeviceFailure(super.message);
}

/// Catch-all for truly unexpected errors.
class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure([super.message = 'Something went wrong']);
}
