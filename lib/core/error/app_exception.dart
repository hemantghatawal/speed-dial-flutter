/// Domain-level failures. The data layer maps raw SDK/platform errors into
/// these; the UI maps them to user-facing messages in one place.
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'Network unavailable']);
}

class AuthException extends AppException {
  const AuthException([super.message = 'Authentication failed']);

  /// Sign-in dismissed by the user — not an error worth surfacing loudly.
  const AuthException.cancelled() : this('Sign-in cancelled');

  bool get isCancelled => message == 'Sign-in cancelled';
}

class PermissionException extends AppException {
  const PermissionException(super.message, {this.permanentlyDenied = false});

  final bool permanentlyDenied;
}

class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// A platform action (dial, sms, WhatsApp) could not be launched.
class PlatformActionException extends AppException {
  const PlatformActionException(super.message);
}
