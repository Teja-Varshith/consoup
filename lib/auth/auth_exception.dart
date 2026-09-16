/// A failure the user can be shown directly: [message] is always safe to
/// render, [code] is for branching/logging and [cause] keeps the original error.
class AuthException implements Exception {
  final String code;
  final String message;
  final Object? cause;

  const AuthException({required this.code, required this.message, this.cause});

  const AuthException.cancelled({Object? cause})
    : this(
        code: cancelledCode,
        message: 'Sign-in was cancelled.',
        cause: cause,
      );

  const AuthException.unknown({Object? cause})
    : this(
        code: 'unknown',
        message: 'Something went wrong. Please try again.',
        cause: cause,
      );

  static const cancelledCode = 'cancelled';

  /// The user backed out of the Google sheet. Not an error worth alarming
  /// them about — callers surface this as a neutral message, never a failure.
  bool get isCancelled => code == cancelledCode;

  @override
  String toString() => 'AuthException($code): $message';
}
